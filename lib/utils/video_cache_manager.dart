import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Disk cache for template / preview videos.
/// Keeps many files (cheap); live players stay limited separately.
class AppVideoCache {
  AppVideoCache._();

  static const String _key = 'app_video_cache';
  static const int maxCachedVideos = 50;
  static const Duration stalePeriod = Duration(days: 14);

  static final CacheManager instance = CacheManager(
    Config(
      _key,
      stalePeriod: stalePeriod,
      maxNrOfCacheObjects: maxCachedVideos,
    ),
  );

  /// Returns a local file for [url], downloading when needed.
  static Future<File> getFile(String url) {
    return instance.getSingleFile(url);
  }

  /// Warm the cache for upcoming / recently visited category videos.
  static void prefetch(Iterable<String> urls, {int limit = 12}) {
    var count = 0;
    for (final url in urls) {
      if (!url.startsWith('http')) continue;
      if (count >= limit) break;
      count++;
      instance.downloadFile(url).then((_) {}, onError: (Object e) {
        if (kDebugMode) {
          debugPrint('AppVideoCache prefetch error: $e');
        }
      });
    }
  }
}
