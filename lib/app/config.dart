/// Cloudinary settings that are safe to commit.
///
/// The cloud name and the unsigned upload preset only identify the account
/// and the upload rules. They are not secrets, so the school can build the
/// app. The Cloudinary API secret must never be added to this file or to
/// any other file in the app. An unsigned preset cannot delete photos.
abstract final class AppConfig {
  /// Product environment name from the Cloudinary dashboard.
  static const String cloudinaryCloudName = 'ndkuozfw';

  /// Name of the unsigned upload preset created in the Cloudinary console.
  static const String cloudinaryUploadPreset = 'hidden_corners_unsigned';

  /// Folder the preset stores place photos in.
  static const String cloudinaryFolder = 'hidden_corners';
}
