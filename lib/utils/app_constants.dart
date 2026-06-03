/// App-wide constants such as legal document URLs and support contact.
///
/// The privacy policy and terms of service are kept as markdown documents at
/// the repository root and served via GitHub. Replace these with your own
/// hosted URLs (e.g. a custom domain) before publishing to the stores — both
/// Apple App Store and Google Play require a publicly reachable privacy policy.
class AppConstants {
  AppConstants._();

  /// Public URL of the privacy policy. Required by the App Store / Play Store.
  static const String privacyPolicyUrl =
      'https://github.com/rachiddaoud/silva/blob/main/PRIVACY_POLICY.md';

  /// Public URL of the terms of service.
  static const String termsOfServiceUrl =
      'https://github.com/rachiddaoud/silva/blob/main/TERMS_OF_SERVICE.md';

  /// Support / feedback contact address.
  static const String supportEmail = 'daoud.mohamed.rachid@gmail.com';
}
