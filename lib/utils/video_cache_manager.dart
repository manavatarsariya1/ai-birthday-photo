import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Disk cache for template preview videos and the Home autoplay video.
/// Kept small and short-lived to save phone space: only videos the user
/// held to preview (and Home's) are stored; the oldest go first.
class AppVideoCache {
  AppVideoCache._();

  static const String _key = 'app_video_cache';
  static const int maxCachedVideos = 15;
  static const Duration stalePeriod = Duration(days: 3);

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
      instance
          .downloadFile(url)
          .then(
            (_) {},
            onError: (Object e) {
              if (kDebugMode) {
                debugPrint('AppVideoCache prefetch error: $e');
              }
            },
          );
    }
  }
}
