import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../constant/app_strings.dart';
import '../data/models/templates_api_model.dart';
import '../services/log_event_manager.dart';
import 'app_toast.dart';

/// Face check for templates the backend marks `singleFace: true`.
///
/// The backend does NOT check faces itself: it trusts the app. So every
/// path that sends photos for generation must pass through [validate]
/// (it is also called inside `GenerationScreen.startGenerationJob`, the
/// last stop before upload).
class FaceCheck {
  FaceCheck._();

  /// Faces found per file (path + size + modified), so the same photo is
  /// not scanned again on pick → Generate → upload.
  static final Map<String, int> _countCache = {};

  /// Number of faces in [file].
  ///
  /// Uses ML Kit's accurate mode; when it finds exactly one face, a second
  /// pass in fast mode runs too and the higher count wins, so a second face
  /// missed by one mode still blocks the photo.
  static Future<int> countFaces(File file) async {
    final key = _keyOf(file);
    final cached = _countCache[key];
    if (cached != null) return cached;

    final input = InputImage.fromFile(file);
    var count = await _detect(input, FaceDetectorMode.accurate);
    if (count == 1) {
      final fast = await _detect(input, FaceDetectorMode.fast);
      if (fast > count) count = fast;
    }
    _countCache[key] = count;
    return count;
  }

  static Future<int> _detect(InputImage input, FaceDetectorMode mode) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(performanceMode: mode, minFaceSize: 0.1),
    );
    try {
      final faces = await detector.processImage(input);
      return faces.length;
    } finally {
      await detector.close();
    }
  }

  static String _keyOf(File file) {
    try {
      final stat = file.statSync();
      return '${file.path}|${stat.size}|${stat.modified.millisecondsSinceEpoch}';
    } catch (_) {
      return file.path;
    }
  }

  /// Checks [files] against [template]. Shows the toast and returns false
  /// when a photo has no face or more than one face. Templates with
  /// `singleFace: false` always pass.
  static Future<bool> validate(
    TemplateItemModel? template,
    List<File> files,
  ) async {
    if (template?.singleFace != true) return true;
    for (final file in files) {
      int count;
      try {
        count = await countFaces(file);
      } catch (e) {
        // Detector itself failed (not a face problem): let it through
        // rather than block the user, and log it.
        if (kDebugMode) debugPrint('[FaceCheck] detector error: $e');
        LogEventManager.logFaceValidationFailed(
          faceCount: -1,
          singleFace: true,
          reason: 'detector_error',
        );
        continue;
      }
      if (count == 0) {
        LogEventManager.logFaceValidationFailed(
          faceCount: 0,
          singleFace: true,
          reason: 'no_face',
        );
        AppToast.showInfo(AppStrings.noFaceDetectedUpload);
        return false;
      }
      if (count > 1) {
        LogEventManager.logFaceValidationFailed(
          faceCount: count,
          singleFace: true,
          reason: 'multiple_faces',
        );
        AppToast.showInfo(AppStrings.multipleFacesDetectedUpload);
        return false;
      }
    }
    LogEventManager.logFaceValidationSuccess(faceCount: 1, singleFace: true);
    return true;
  }
}
