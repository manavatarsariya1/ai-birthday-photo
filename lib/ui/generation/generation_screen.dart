import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';

import '../../constant/app_constant.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../constant/app_strings.dart';
import '../../controllers/anniversary/anniversary_controller.dart';
import '../../controllers/home/home_controller.dart';
import '../../controllers/templates/templates_controller.dart';
import '../../data/models/templates_api_model.dart';
import '../../services/api_service.dart';
import '../../services/generation_job_poll_service.dart';
import '../../services/generation_progress.dart';
import '../../services/generation_result_opener.dart';
import '../../services/log_event_manager.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_app_sheets.dart';
import '../../utils/common_birthday_dialog.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../result/result_screen.dart';
import '../../utils/status_bar_color.dart';
import '../../utils/media_type_sniffer.dart';
import '../../utils/face_check.dart';

class GenerationStartResult {
  final String jobId;
  final int initialProgress;

  const GenerationStartResult({required this.jobId, this.initialProgress = 0});
}

class GenerationScreen extends StatefulWidget {
  final File imageFile;
  final File? imageFile2;
  final bool isVideo;
  final TemplateItemModel? template;
  final String customEndpoint;
  final String imageFieldName;
  final Map<String, String>? extraFields;
  final String? initialJobId;
  final int initialProgress;
  final String? adLabel;
  final bool isRegenerate;

  /// photo / video / card / anniversary — used for generation analytics.
  String get generationType => customEndpoint == 'generations/card'
      ? 'card'
      : adLabel == ADLabelKey.anniGenerationScreen
      ? 'anniversary'
      : isVideo
      ? 'video'
      : 'photo';

  const GenerationScreen({
    super.key,
    required this.imageFile,
    this.imageFile2,
    this.isVideo = false,
    this.template,
    this.customEndpoint = 'generations/generate',
    this.imageFieldName = 'image_1',
    this.extraFields,
    this.initialJobId,
    this.initialProgress = 0,
    this.adLabel,
    this.isRegenerate = false,
  });

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
  }

  /// Resends with the same Idempotency-Key when the start call got no
  /// response at all (max 2, 3 s apart).
  static const int _maxNoResponseRetries = 2;

  static String _errorCodeOf(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final err = decoded['error'];
        if (err is Map && err['code'] != null) return err['code'].toString();
        if (decoded['code'] != null) return decoded['code'].toString();
        final data = decoded['data'];
        if (data is Map && data['errorCode'] != null) {
          return data['errorCode'].toString();
        }
      }
    } catch (_) {}
    return '';
  }

  /// Backend code when the uploaded photo fails the nudity check.
  static const String nsfwErrorCode = 'NSFW_IMAGE_DETECTED';

  /// True when a job / response `data` map says the photo was rejected.
  static bool isNsfwError(Map data) =>
      data['errorCode']?.toString().toUpperCase() == nsfwErrorCode;

  // ── Analytics ──────────────────────────────────────────────────────────────
  /// photo / video / card / anniversary, by job id — set when the job starts,
  /// read when it finishes ({type}_generation_success / _fail).
  static final Map<String, _GenerationMeta> _jobMeta = {};

  static void _logStartFail(
    _GenerationMeta meta, {
    required String reason,
    int? statusCode,
    String? errorCode,
    String? errorMessage,
  }) {
    LogEventManager.logGenerationFail(
      type: meta.type,
      stage: 'start',
      reason: reason,
      templateId: meta.templateId,
      templateName: meta.templateName,
      imageCount: meta.imageCount,
      isRegenerate: meta.isRegenerate,
      statusCode: statusCode,
      errorCode: errorCode,
      errorMessage: errorMessage,
      durationSec: meta.elapsedSec,
    );
  }

  /// Backend category (sub-category) name of [template], e.g. "Baby", for
  /// the notifications. Empty when it can't be found.
  static String categoryNameFor(
    TemplateItemModel? template,
    String generationType,
  ) {
    final id = template?.id ?? '';
    if (id.isEmpty) return '';
    String fromTemplates() => Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>().categoryNameOf(id)
        : '';
    if (generationType == 'anniversary') {
      final n = AnniversaryController.categoryNameOf(id);
      return n.isNotEmpty ? n : fromTemplates();
    }
    final n = fromTemplates();
    return n.isNotEmpty ? n : AnniversaryController.categoryNameOf(id);
  }

  /// [generationType]: `photo`, `video`, `card` or `anniversary` (analytics).
  static Future<GenerationStartResult?> startGenerationJob({
    required File imageFile,
    File? imageFile2,
    TemplateItemModel? template,
    String customEndpoint = 'generations/generate',
    String imageFieldName = 'image_1',
    Map<String, String>? extraFields,
    String generationType = 'photo',
    bool isRegenerate = false,
  }) async {
    final meta = _GenerationMeta(
      type: generationType,
      templateId: template?.id ?? '',
      templateName: template?.name ?? '',
      imageCount: imageFile2 != null ? 2 : 1,
      isRegenerate: isRegenerate,
    );
    // Backend does not check faces: never upload a photo that breaks the
    // template's `singleFace` rule, whatever screen started the job.
    if (!await FaceCheck.validate(template, [imageFile, ?imageFile2])) {
      return null;
    }
    final url = '$baseUrl$customEndpoint';
    try {
      String appCheckToken = '';
      try {
        appCheckToken = await FirebaseAppCheck.instance.getToken() ?? '';
      } catch (e) {
        if (kDebugMode) {
          debugPrint('AppCheck token error: $e');
        }
      }

      // Idempotency-Key rules (backend):
      //  • every Generate tap → a NEW key (this call);
      //  • no response (network error / timeout) → resend with the SAME key
      //    (server returns the same job, never charges twice);
      //  • 409 IDEMPOTENCY_KEY_REUSED → make a new key and send again.
      var idempotencyKey = _generateUuidV4();
      var noResponseRetries = 0;
      var keyReusedRetried = false;
      http.Response? response;
      while (true) {
        // Multipart files are single-use streams → rebuild per attempt.
        final files = <http.MultipartFile>[
          await http.MultipartFile.fromPath(imageFieldName, imageFile.path),
          if (imageFile2 != null)
            await http.MultipartFile.fromPath(
              // Card API names its fields image1 / image2; the photo API
              // uses image_1 / image_2.
              imageFieldName == 'image1' ? 'image2' : 'image_2',
              imageFile2.path,
            ),
        ];
        response = await ApiService.multipartPost(
          url: url,
          fields: {'prompt_id': template?.id ?? '', ...?extraFields},
          files: files,
          headers: {
            'Idempotency-Key': idempotencyKey,
            if (appCheckToken.isNotEmpty) 'X-Firebase-AppCheck': appCheckToken,
          },
        );
        if (response == null && noResponseRetries < _maxNoResponseRetries) {
          noResponseRetries++;
          LogEventManager.logGenerationStartRetry(
            type: meta.type,
            reason: 'no_response',
            attempt: noResponseRetries,
            sameKey: true,
            templateId: meta.templateId,
            failReason: ApiService.lastFailure(url)?.reason,
          );
          await Future.delayed(const Duration(seconds: 3));
          continue; // same key
        }
        if (response?.statusCode == 409 &&
            !keyReusedRetried &&
            _errorCodeOf(response!) == 'IDEMPOTENCY_KEY_REUSED') {
          keyReusedRetried = true;
          LogEventManager.logGenerationStartRetry(
            type: meta.type,
            reason: 'key_reused',
            attempt: 1,
            sameKey: false,
            templateId: meta.templateId,
            statusCode: 409,
          );
          idempotencyKey = _generateUuidV4();
          continue; // new key
        }
        break;
      }

      if (response != null &&
          (response.statusCode == 200 || response.statusCode == 201)) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        final jobId = data?['jobId']?.toString() ?? '';
        final initialProgress = (data?['progress'] as num?)?.toInt() ?? 0;
        if (jobId.isEmpty) {
          _logStartFail(
            meta,
            reason: 'no_job_id',
            statusCode: response.statusCode,
          );
        }
        if (jobId.isNotEmpty) {
          _jobMeta[jobId] = meta;
          // Start background polling immediately so credits/status keep
          // settling even if the user kills the app before the UI mounts.
          await GenerationJobPollService.start(
            jobId: jobId,
            isVideo: generationType == 'video',
            isCard: customEndpoint == 'generations/card',
            imagePath: imageFile.path,
            endpoint: customEndpoint,
            kind: generationType,
            templateName: categoryNameFor(template, generationType),
          );
          return GenerationStartResult(
            jobId: jobId,
            initialProgress: initialProgress,
          );
        }
      }

      String msg = 'generationFailedTryAgain'.tr;
      String errorCode = '';
      if (response != null && response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          if (decoded['message'] != null) {
            msg = decoded['message'].toString();
          }
          if (decoded['error'] is Map) {
            errorCode = decoded['error']['code']?.toString() ?? '';
          }
          // Photo rejected right at upload → NSFW dialog, no toast.
          final data = decoded['data'];
          if (errorCode == nsfwErrorCode ||
              (data is Map && isNsfwError(data))) {
            _logStartFail(
              meta,
              reason: 'nsfw',
              statusCode: response.statusCode,
              errorCode: nsfwErrorCode,
            );
            CommonBirthdayDialog.showNsfwPhoto();
            return null;
          }
        } catch (_) {}
      }
      if (response?.statusCode == 402 || errorCode == 'INSUFFICIENT_CREDITS') {
        _logStartFail(
          meta,
          reason: 'insufficient_credits',
          statusCode: response?.statusCode,
          errorCode: errorCode,
        );
        CommonAppSheets.showInsufficientCredits();
        return null;
      }
      if (response == null) {
        final failure = ApiService.lastFailure(url);
        _logStartFail(
          meta,
          reason: failure?.reason ?? 'network',
          errorMessage: failure?.message,
        );
      } else if (response.statusCode != 200 && response.statusCode != 201) {
        _logStartFail(
          meta,
          reason: 'http_${response.statusCode}',
          statusCode: response.statusCode,
          errorCode: errorCode,
          errorMessage: msg,
        );
      }
      AppToast.showError(msg);
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Generate API error: $e');
      }
      _logStartFail(
        meta,
        reason: 'exception',
        errorMessage: e.runtimeType.toString(),
      );
      AppToast.showError('generationFailedTryAgain'.tr);
      return null;
    }
  }

  @override
  State<GenerationScreen> createState() => _GenerationScreenState();
}

class _GenerationScreenState extends State<GenerationScreen>
    with
        SingleTickerProviderStateMixin,
        ScreenAnalyticsMixin<GenerationScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.generation;

  int _percent = 0;

  /// Smooths the server percent (fast up to it, then a slow creep).
  GenerationProgress _progress = GenerationProgress(
    introPercent: GenerationProgress.introPercent,
  );
  Timer? _timer;

  /// Server error text when the job failed (shows Try again / Go back).
  String? _failedMessage;

  /// Try again tapped — starting a new job.
  bool _retrying = false;

  /// Drives the light sweep on the border, same speed as the photo shimmer.
  late final AnimationController _borderShimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _progress.setServer(widget.initialProgress);
    _startProgressTimers();
    if (widget.initialJobId != null && widget.initialJobId!.isNotEmpty) {
      _startBackgroundPoll(widget.initialJobId!);
      _pollJobStatus(widget.initialJobId!);
    } else {
      _callGenerateApi();
    }
  }

  void _startProgressTimers() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      _progress.step(0.1);
      // 100 only when the job is really done (set there).
      final v = _progress.value.clamp(0, 99);
      if (v != _percent) setState(() => _percent = v);
    });
  }

  /// "Try again" after a failed job: a NEW Generate tap → new
  /// Idempotency-Key (inside startGenerationJob). Credits of the failed job
  /// were already refunded by the server.
  Future<void> _onTryAgain() async {
    if (_retrying) return;
    LogEventManager.logClick(AnalyticsScreen.generation, 'try_again');
    setState(() => _retrying = true);
    final result = await GenerationScreen.startGenerationJob(
      imageFile: widget.imageFile,
      imageFile2: widget.imageFile2,
      template: widget.template,
      customEndpoint: widget.customEndpoint,
      imageFieldName: widget.imageFieldName,
      extraFields: widget.extraFields,
      generationType: widget.generationType,
      isRegenerate: widget.isRegenerate,
    );
    if (!mounted) return;
    if (result == null) {
      // Start failed (toast / insufficient credits / NSFW already shown).
      setState(() => _retrying = false);
      return;
    }
    setState(() {
      _failedMessage = null;
      _retrying = false;
      _percent = 0;
      _progress = GenerationProgress(
        introPercent: GenerationProgress.introPercent,
      )..setServer(result.initialProgress);
    });
    _startProgressTimers();
    await _pollJobStatus(result.jobId);
  }

  void _onGoBack() {
    if (_retrying) return;
    LogEventManager.logBackClick(AnalyticsScreen.generation);
    Get.back();
  }

  Future<void> _startBackgroundPoll(String jobId) {
    return GenerationJobPollService.start(
      jobId: jobId,
      isVideo: widget.isVideo,
      isCard: widget.customEndpoint == 'generations/card',
      imagePath: widget.imageFile.path,
      endpoint: widget.customEndpoint,
      kind: widget.generationType,
      templateName: GenerationScreen.categoryNameFor(
        widget.template,
        widget.generationType,
      ),
    );
  }

  Future<void> _callGenerateApi() async {
    final result = await GenerationScreen.startGenerationJob(
      imageFile: widget.imageFile,
      imageFile2: widget.imageFile2,
      template: widget.template,
      customEndpoint: widget.customEndpoint,
      imageFieldName: widget.imageFieldName,
      extraFields: widget.extraFields,
      generationType: widget.generationType,
      isRegenerate: widget.isRegenerate,
    );
    if (!mounted) return;
    if (result != null) {
      _progress.setServer(result.initialProgress);
      await _startBackgroundPoll(result.jobId);
      await _pollJobStatus(result.jobId);
    } else {
      Get.back();
    }
  }

  /// Meta saved when the job started; rebuilt from the widget if missing.
  _GenerationMeta _metaFor(String jobId) =>
      GenerationScreen._jobMeta[jobId] ??
      _GenerationMeta(
        type: widget.generationType,
        templateId: widget.template?.id ?? '',
        templateName: widget.template?.name ?? '',
        imageCount: widget.imageFile2 != null ? 2 : 1,
        isRegenerate: widget.isRegenerate,
      );

  void _logJobSuccess(String jobId) {
    final meta = _metaFor(jobId);
    GenerationScreen._jobMeta.remove(jobId);
    LogEventManager.logGenerationSuccess(
      type: meta.type,
      jobId: jobId,
      templateId: meta.templateId,
      templateName: meta.templateName,
      imageCount: meta.imageCount,
      isRegenerate: meta.isRegenerate,
      durationSec: meta.elapsedSec,
      credits: widget.template?.credits,
    );
  }

  void _logJobFail(
    String jobId,
    Map<String, dynamic> data, {
    required bool nsfw,
  }) {
    final meta = _metaFor(jobId);
    GenerationScreen._jobMeta.remove(jobId);
    LogEventManager.logGenerationFail(
      type: meta.type,
      stage: 'job',
      reason: nsfw ? 'nsfw' : 'job_failed',
      templateId: meta.templateId,
      templateName: meta.templateName,
      imageCount: meta.imageCount,
      isRegenerate: meta.isRegenerate,
      jobId: jobId,
      errorCode: data['errorCode']?.toString(),
      errorMessage: data['error']?.toString(),
      durationSec: meta.elapsedSec,
    );
  }

  Future<void> _pollJobStatus(String jobId) async {
    while (mounted) {
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      try {
        final res = await ApiService.get(
          url: '${baseUrl}generations/job/$jobId',
          // Polls every 2s — skip api_call/api_success spam (api_fail kept).
          trackCall: false,
        );
        if (!mounted) return;

        if (res != null && res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final data = decoded['data'] as Map<String, dynamic>?;
          if (data == null) continue;

          final status = data['status']?.toString().toLowerCase() ?? '';
          final progress = (data['progress'] as num?)?.toInt();
          final resultUrl = data['resultUrl']?.toString();

          _progress.setServer(progress);

          if (status == 'completed' &&
              resultUrl != null &&
              resultUrl.isNotEmpty) {
            // The result screen opens next: not "New" in Creations.
            GenerationResultOpener.markShown(jobId);
            // Out of the queue, saved to Creations, and a "ready"
            // notification when the app is in the background.
            await GenerationJobPollService.onTerminalStatus(
              jobId: jobId,
              status: 'completed',
              resultUrl: resultUrl,
              kind: widget.generationType,
              imagePath: widget.imageFile.path,
            );
            _logJobSuccess(jobId);
            if (Get.isRegistered<HomeController>()) {
              Get.find<HomeController>().fetchCredits();
            }
            _timer?.cancel();
            if (mounted) {
              setState(() => _percent = 100);
            }
            if (!mounted) return;
            final mediaType = data['mediaType']?.toString().toLowerCase() ?? '';
            Get.off(
              () => ResultScreen(
                beforeImage: widget.imageFile,
                imageFile2: widget.imageFile2,
                isVideo:
                    widget.isVideo ||
                    mediaType == 'video' ||
                    MediaTypeSniffer.isVideoUrl(resultUrl),
                isCard:
                    widget.customEndpoint == 'generations/card' ||
                    mediaType == 'card',
                isAnniversary: widget.generationType == 'anniversary',
                template: widget.template,
                resultUrl: resultUrl,
                jobId: jobId,
              ),
            );
            return;
          }

          if (status == 'failed' || status == 'error') {
            await GenerationJobPollService.onTerminalStatus(
              jobId: jobId,
              status: status,
              kind: widget.generationType,
              imagePath: widget.imageFile.path,
            );
            _logJobFail(jobId, data, nsfw: GenerationScreen.isNsfwError(data));
            _timer?.cancel();
            // Photo rejected (nudity): back to the photo picker, then our
            // own NSFW dialog (credits are refunded by the backend).
            if (GenerationScreen.isNsfwError(data)) {
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().fetchCredits();
              }
              if (!mounted) return;
              Get.back();
              CommonBirthdayDialog.showNsfwPhoto();
              return;
            }
            // Server refunds the credits → refresh the balance.
            if (Get.isRegistered<HomeController>()) {
              Get.find<HomeController>().fetchCredits();
            }
            if (!mounted) return;
            // No auto-retry: show the server's (user-friendly) error with
            // Try again (new key) / Go back.
            final errText = data['error']?.toString().trim() ?? '';
            LogEventManager.logGenerationFailedView(
              type: widget.generationType,
              jobId: jobId,
              templateId: widget.template?.id ?? '',
              templateName: widget.template?.name ?? '',
              errorCode: data['errorCode']?.toString(),
              errorMessage: errText,
            );
            setState(() {
              _failedMessage = errText.isNotEmpty
                  ? errText
                  : AppStrings.somethingWentWrong;
            });
            return;
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Job poll error: $e');
        }
      }
    }
  }

  /// Status text under the percentage, per generation type.
  String get _statusTitle {
    switch (widget.generationType) {
      case 'card':
        return AppStrings.creatingCard;
      case 'anniversary':
        return AppStrings.creatingAnniversaryMagic;
      case 'video':
        return AppStrings.creatingVideo;
      default:
        return AppStrings.creatingPhoto;
    }
  }

  String get _statusSubtitle {
    switch (widget.generationType) {
      case 'card':
        return AppStrings.creatingCardSub;
      case 'anniversary':
        return AppStrings.creatingAnniversaryMagicSub;
      case 'video':
        return AppStrings.creatingVideoSub;
      default:
        return AppStrings.creatingPhotoSub;
    }
  }

  @override
  void dispose() {
    _borderShimmer.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adLabel =
        widget.adLabel ??
        (widget.isVideo
            ? ADLabelKey.videoGenerationScreen
            : ADLabelKey.photoGenerationScreen);

    return StatusBarColor(
      color: AppColors.backgroundColor,
      child: PopScope(
        // Back is allowed only on the failed state.
        canPop: _failedMessage != null && !_retrying,
        child: Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Column(
                      children: [
                        SizedBox(height: 16.h),

                        // ── Blurred Preview Card ──────────────────
                        // The border fills clockwise from the top centre with the
                        // percentage, changing colour along the way (theme colours).
                        Expanded(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: _percent / 100),
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            builder: (context, progress, child) => CustomPaint(
                              foregroundPainter: _ProgressBorderPainter(
                                progress: progress,
                                shimmer: _borderShimmer,
                                strokeWidth: 3.5.r,
                                radius: 24.r,
                              ),
                              child: child,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(6.r),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18.r),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ImageFiltered(
                                        imageFilter: ImageFilter.blur(
                                          sigmaX: 12,
                                          sigmaY: 12,
                                        ),
                                        child: widget.imageFile2 != null
                                            ? Row(
                                                children: [
                                                  Expanded(
                                                    child: Image.file(
                                                      widget.imageFile,
                                                      height: double.infinity,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                  SizedBox(width: 2.w),
                                                  Expanded(
                                                    child: Image.file(
                                                      widget.imageFile2!,
                                                      height: double.infinity,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                ],
                                              )
                                            : Image.file(
                                                widget.imageFile,
                                                fit: BoxFit.cover,
                                              ),
                                      ),
                                      Container(
                                        color: AppColors.blackColor.withValues(
                                          alpha: 0.16,
                                        ),
                                      ),
                                      Shimmer.fromColors(
                                        baseColor: AppColors.blackColor
                                            .withValues(alpha: 0.08),
                                        highlightColor: AppColors.whiteColor
                                            .withValues(alpha: 0.34),
                                        period: const Duration(
                                          milliseconds: 1400,
                                        ),
                                        child: Container(
                                          color: AppColors.whiteColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // ── Percentage + Status Text (or failed) ──
                        if (_failedMessage != null)
                          _FailedPanel(
                            message: _failedMessage!,
                            retrying: _retrying,
                            onTryAgain: _onTryAgain,
                            onGoBack: _onGoBack,
                          )
                        else ...[
                          // Gradient painted by the text itself (no
                          // ShaderMask layer, which cut the big digits at
                          // the top and bottom on some phones).
                          _GradientPercentText(text: '$_percent%'),

                          SizedBox(height: 2.h),

                          CommonText.text(
                            title: _statusTitle,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            textColor: AppColors.blackColor,
                            textAlign: TextAlign.center,
                          ),

                          SizedBox(height: 6.h),

                          CommonText.text(
                            title: _statusSubtitle,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            textColor: AppColors.blackColor.withValues(
                              alpha: 0.55,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],

                        SizedBox(height: 16.h),
                      ],
                    ),
                  ),
                ),

                // ── Full-width ad pinned to bottom ────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 7.h),
                  child: DynamicAdWidget(
                    adLabel: adLabel,
                    nativeSurface: NativeAdSurface.softPink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Failed job: server error text + Try again (new key) / Go back.
class _FailedPanel extends StatelessWidget {
  final String message;
  final bool retrying;
  final VoidCallback onTryAgain;
  final VoidCallback onGoBack;

  const _FailedPanel({
    required this.message,
    required this.retrying,
    required this.onTryAgain,
    required this.onGoBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline_rounded,
          size: 40.r,
          color: AppColors.primaryPink,
        ),
        SizedBox(height: 8.h),
        CommonText.text(
          title: AppStrings.generationFailed,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          textColor: AppColors.blackColor,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 6.h),
        CommonText.text(
          title: message,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          textColor: AppColors.blackColor.withValues(alpha: 0.6),
          textAlign: TextAlign.center,
          maxLines: 4,
        ),
        SizedBox(height: 16.h),
        CommonButton.primary(
          onTap: retrying ? null : onTryAgain,
          title: AppStrings.tryAgain,
          height: 48.h,
          isLoading: retrying,
        ),
        SizedBox(height: 4.h),
        TextButton(
          onPressed: retrying ? null : onGoBack,
          child: CommonText.text(
            title: AppStrings.goBack,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            textColor: AppColors.blackColor.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

/// Theme progress border: soft pink track + pink→orange fill that grows
/// clockwise from the top centre. Matches [AppColors.primaryGradient].
class _ProgressBorderPainter extends CustomPainter {
  final double progress; // 0..1
  final double strokeWidth;
  final double radius;
  final Animation<double> shimmer;

  _ProgressBorderPainter({
    required this.shimmer,
    required this.progress,
    required this.strokeWidth,
    required this.radius,
  }) : super(repaint: shimmer);

  static Color _themeColorAt(double t) {
    return Color.lerp(
      AppColors.primaryPink,
      AppColors.primaryOrange,
      t.clamp(0.0, 1.0),
    )!;
  }

  Path _borderPath(Rect rect, double r) {
    final cx = rect.center.dx;
    return Path()
      ..moveTo(cx, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + r), radius: Radius.circular(r))
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(
        Offset(rect.right - r, rect.bottom),
        radius: Radius.circular(r),
      )
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - r),
        radius: Radius.circular(r),
      )
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(Offset(rect.left + r, rect.top), radius: Radius.circular(r))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final r = radius.clamp(0.0, rect.shortestSide / 2);
    final path = _borderPath(rect, r);

    // Soft theme track (unfilled).
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.primaryPink.withValues(alpha: 0.18),
    );

    final value = progress.clamp(0.0, 1.0);
    if (value <= 0) return;

    final metric = path.computeMetrics().first;
    final total = metric.length;
    final filled = total * value;

    // Smooth theme gradient along the filled arc.
    const step = 2.0;
    final segPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    for (double start = 0; start < filled; start += step) {
      final end = min(start + step + 0.8, filled);
      final midT = ((start + end) / 2) / total;
      segPaint.color = _themeColorAt(midT);
      canvas.drawPath(metric.extractPath(start, end), segPaint);
    }

    // Soft caps so corners look continuous.
    final capPaint = Paint()..isAntiAlias = true;
    final head = metric.getTangentForOffset(0);
    final tail = metric.getTangentForOffset(filled);
    if (head != null) {
      canvas.drawCircle(
        head.position,
        strokeWidth / 2,
        capPaint..color = _themeColorAt(0),
      );
    }
    if (tail != null && value < 1) {
      canvas.drawCircle(
        tail.position,
        strokeWidth / 2,
        capPaint..color = _themeColorAt(value),
      );
    }

    // Soft highlight sweep over filled border (theme-tinted).
    final t = shimmer.value;
    final sweepWidth = size.width * 0.55;
    final sweepLeft = -sweepWidth + (size.width + sweepWidth * 2) * t;
    canvas.drawPath(
      metric.extractPath(0, filled),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(sweepLeft, 0, sweepWidth, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressBorderPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.radius != radius;
}

/// What a generation job was, for {type}_generation_success / _fail.
class _GenerationMeta {
  final String type;
  final String templateId;
  final String templateName;
  final int imageCount;
  final bool isRegenerate;
  final Stopwatch _clock = Stopwatch()..start();

  _GenerationMeta({
    required this.type,
    required this.templateId,
    required this.templateName,
    required this.imageCount,
    required this.isRegenerate,
  });

  int get elapsedSec => _clock.elapsed.inSeconds;
}

/// Big "45%" with the pink → orange gradient, drawn with the text's own
/// paint and a line height that leaves room for the whole glyphs.
class _GradientPercentText extends StatelessWidget {
  const _GradientPercentText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 44.sp,
      fontWeight: FontWeight.w600,
      height: 1.3,
    );
    // Size of the text, so the gradient spans exactly from its left to its
    // right edge (like before).
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = painter.size;
    painter.dispose();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: style.copyWith(
          foreground: Paint()
            ..shader = AppColors.primaryGradient.createShader(
              Rect.fromLTWH(0, 0, size.width, size.height),
            ),
        ),
      ),
    );
  }
}
