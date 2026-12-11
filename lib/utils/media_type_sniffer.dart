import 'dart:io';

/// Tells a generated result's real kind (photo or video) from what the
/// backend actually sent, instead of trusting which tab or flow started it.
class MediaTypeSniffer {
  MediaTypeSniffer._();

  static const _videoExts = ['.mp4', '.mov', '.m4v', '.webm', '.mkv', '.avi'];

  /// The URL's path ends in a video extension.
  static bool isVideoUrl(String url) {
    final p = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    return _videoExts.any(p.endsWith);
  }

  /// From the file's first bytes: true = video, false = image, null = can't
  /// tell.
  static bool? isVideoBytes(List<int> b) {
    if (b.length < 12) return null;
    // PNG, JPEG, GIF, WebP (RIFF....WEBP).
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return false;
    }
    if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return false;
    if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return false;
    if (b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 &&
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50) {
      return false;
    }
    // WebM / MKV.
    if (b[0] == 0x1A && b[1] == 0x45 && b[2] == 0xDF && b[3] == 0xA3) {
      return true;
    }
    // ISO media ("....ftyp<brand>"): MP4 / MOV, except HEIC / AVIF images.
    if (b[4] == 0x66 && b[5] == 0x74 && b[6] == 0x79 && b[7] == 0x70) {
      final brand = String.fromCharCodes(b.sublist(8, 12)).toLowerCase();
      const imageBrands = ['heic', 'heix', 'hevc', 'mif1', 'msf1', 'avif'];
      return !imageBrands.contains(brand);
    }
    return null;
  }

  /// Image file extension from the first bytes ('png' when unknown).
  static String imageExt(List<int> b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8) return 'jpg';
    if (b.length >= 12 && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42) {
      return 'webp';
    }
    if (b.length >= 3 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) {
      return 'gif';
    }
    return 'png';
  }

  /// First bytes of a saved file (empty if it can't be read).
  static Future<List<int>> head(String path) async {
    try {
      final f = await File(path).open();
      try {
        return await f.read(16);
      } finally {
        await f.close();
      }
    } catch (_) {
      return const [];
    }
  }

  /// Whether the download is a video: its bytes first, then the
  /// Content-Type header, then the URL, then what the flow expected.
  static bool resultIsVideo({
    required List<int> bytes,
    String? contentType,
    required String url,
    required bool expectedVideo,
  }) {
    final byBytes = isVideoBytes(bytes);
    if (byBytes != null) return byBytes;
    final ct = (contentType ?? '').toLowerCase();
    if (ct.startsWith('video/')) return true;
    if (ct.startsWith('image/')) return false;
    if (isVideoUrl(url)) return true;
    return expectedVideo;
  }
}
