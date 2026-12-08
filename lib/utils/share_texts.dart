import '../data/models/creation_model.dart';

/// Feature-specific message sent with every share. Always English, whatever
/// the app language. The app link is always added after it by
/// `shareTextWithLink` (see app_constant.dart).
class ShareTexts {
  ShareTexts._();

  static const String _app = 'Birthday Photo & Video Maker';

  /// Added under the user's caption.
  static const String caption =
      '✨ Loved this caption? Find hundreds more birthday & anniversary '
      'captions in $_app:';
  static const String photo =
      '🎉 I created this birthday photo with AI in seconds! Make your own '
      'with $_app:';
  static const String video =
      '🎬 Check out this birthday video I made with AI! Create yours with '
      '$_app:';
  static const String card =
      '💌 I designed this birthday card just for you! Make your own cards '
      'with $_app:';
  static const String anniversary =
      '💕 Celebrating love with this AI anniversary photo! Create yours with '
      '$_app:';

  /// General app message (no specific feature).
  static const String app =
      '🎂 Create stunning birthday & anniversary photos, videos and cards '
      'with AI using $_app:';

  /// Age result: "I'm 26 years, 3 months and 12 days old! …".
  static String ageResult({
    required int years,
    required int months,
    required int days,
  }) =>
      "I'm $years years, $months months and $days days old! 🎂 Find your "
      'exact age with $_app:';

  /// Message for a generated result. Anniversary results are photos only.
  static String forResult({
    bool isVideo = false,
    bool isCard = false,
    bool isAnniversary = false,
  }) {
    if (isCard) return card;
    if (isAnniversary) return anniversary;
    if (isVideo) return video;
    return photo;
  }

  /// Message for a saved creation (My Creations).
  static String forCreation(CreationItemModel item) => forResult(
    isVideo: item.type == 'video',
    isCard: item.type == 'card',
    isAnniversary: item.isAnniversary,
  );

  /// Caption + the caption share line.
  static String captionMessage(String captionText) {
    final text = captionText.trim();
    return text.isEmpty ? caption : '$text\n\n$caption';
  }
}
