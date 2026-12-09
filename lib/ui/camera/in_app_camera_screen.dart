import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';

class InAppCameraScreen extends StatefulWidget {
  const InAppCameraScreen({super.key});

  @override
  State<InAppCameraScreen> createState() => _InAppCameraScreenState();
}

class _InAppCameraScreenState extends State<InAppCameraScreen>
    with ScreenAnalyticsMixin<InAppCameraScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.inAppCamera;

  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;
  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;

  bool get _isFrontCamera =>
      _cameras.isNotEmpty &&
      _cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front;

  bool get _isFlashOn => _flashMode != FlashMode.off;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _errorMessage = 'No camera found';
          });
        }
        return;
      }
      // Open the front (selfie) camera by default when there is one.
      final frontIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIndex >= 0 ? frontIndex : 0;
      await _startCameraController(_selectedCameraIndex);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Camera permission denied or unavailable';
        });
      }
    }
  }

  Future<void> _startCameraController(int index) async {
    final prev = _controller;
    if (prev != null) {
      await prev.dispose();
    }

    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      await _applyLedFlash(controller);
      if (mounted) {
        setState(() {
          _controller = controller;
          _isInitializing = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Failed to initialize camera';
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializing) return;
    setState(() => _isInitializing = true);
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _startCameraController(_selectedCameraIndex);
  }

  /// Back camera: LED torch on/off. Front camera: no flash (LED stays off).
  Future<void> _applyLedFlash(CameraController controller) async {
    try {
      await controller.setFlashMode(
        _isFrontCamera ? FlashMode.off : _flashMode,
      );
    } catch (_) {
      // Device has no flash unit for this camera; ignore.
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    setState(() {
      _flashMode = _isFlashOn ? FlashMode.off : FlashMode.torch;
    });
    await _applyLedFlash(controller);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      var path = file.path;
      // The selfie preview is a mirror, but the saved photo is not, so it
      // looked flipped after capture. Save it as the user saw it.
      if (_isFrontCamera) {
        path = await compute(_mirrorPhoto, path);
      }
      if (mounted) {
        Get.back(result: File(path));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildCameraScaffold();
  }

  Widget _buildCameraScaffold() {
    return Scaffold(
      backgroundColor: const Color(0xFF141118),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      logBackClick();
                      Get.back();
                    },
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: AppColors.whiteColor,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (_cameras.length > 1)
                        _CircleActionButton(
                          icon: Icons.cameraswitch_outlined,
                          onTap: () {
                            LogEventManager.logClick(
                              AnalyticsScreen.inAppCamera,
                              'switch_camera',
                            );
                            _switchCamera();
                          },
                        ),
                      // Flash only for the back camera — hidden until the
                      // cameras are loaded so it never flashes on screen.
                      if (_cameras.isNotEmpty && !_isFrontCamera) ...[
                        if (_cameras.length > 1) SizedBox(width: 10.w),
                        _CircleActionButton(
                          icon: _flashMode == FlashMode.off
                              ? Icons.flash_off
                              : Icons.flash_on,
                          onTap: () {
                            LogEventManager.logClick(
                              AnalyticsScreen.inAppCamera,
                              'flash',
                              {'state': _isFlashOn ? 'off' : 'on'},
                            );
                            _toggleFlash();
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // ── Rounded Camera Preview Frame ──────────────────────────
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24.r),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_isInitializing)
                        Container(
                          color: const Color(0xFF221E28),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryPink,
                            ),
                          ),
                        )
                      else if (_errorMessage != null)
                        Container(
                          color: const Color(0xFF221E28),
                          child: Center(
                            child: CommonText.text(
                              title: _errorMessage!,
                              fontSize: 14,
                              textColor: AppColors.whiteColor,
                            ),
                          ),
                        )
                      else if (_controller != null &&
                          _controller!.value.isInitialized)
                        FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _controller!.value.previewSize?.height ?? 1,
                            height: _controller!.value.previewSize?.width ?? 1,
                            child: CameraPreview(_controller!),
                          ),
                        ),

                      // Corner Brackets
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.all(18.r),
                          child: CustomPaint(painter: _CornerBracketsPainter()),
                        ),
                      ),

                      // Top Tip Pill
                      Positioned(
                        top: 16.h,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.blackColor.withValues(
                                alpha: 0.55,
                              ),
                              borderRadius: BorderRadius.circular(9999.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 14.r,
                                  color: const Color(0xFFFFD54F),
                                ),
                                SizedBox(width: 6.w),
                                CommonText.text(
                                  title:
                                      'Use a clear, well-lit photo for best results',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  textColor: AppColors.whiteColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom Gradient Shutter Button ────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24.h),
              child: GestureDetector(
                onTap: () {
                  LogEventManager.logClick(
                    AnalyticsScreen.inAppCamera,
                    'capture',
                  );
                  _capturePhoto();
                },
                child: Container(
                  width: 72.r,
                  height: 72.r,
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.whiteColor, width: 3.r),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _isCapturing ? null : AppColors.primaryGradient,
                      color: _isCapturing
                          ? AppColors.primaryPink.withValues(alpha: 0.6)
                          : null,
                    ),
                    child: Center(
                      child: Container(
                        width: 18.r,
                        height: 18.r,
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornerBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 22.0;

    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, len),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: AppColors.blackColor.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20.r, color: AppColors.whiteColor),
      ),
    );
  }
}

/// Flips a selfie left-right (after applying its EXIF rotation, so the flip
/// is along the right axis). Returns the new file, or [path] unchanged if
/// anything fails (better an unflipped photo than none).
Future<String> _mirrorPhoto(String path) async {
  try {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return path;
    final upright = img.bakeOrientation(decoded);
    final mirrored = img.flipHorizontal(upright);
    final dot = path.lastIndexOf('.');
    final base = dot > path.lastIndexOf('/') ? path.substring(0, dot) : path;
    final out = File('${base}_mirrored.jpg');
    await out.writeAsBytes(img.encodeJpg(mirrored, quality: 92), flush: true);
    return out.path;
  } catch (_) {
    return path;
  }
}
