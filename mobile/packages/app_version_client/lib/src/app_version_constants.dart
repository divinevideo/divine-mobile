/// Constants for the GitHub Releases, App Store lookup and Zapstore APIs.
abstract class AppVersionConstants {
  /// GitHub repository owner.
  static const repoOwner = 'divinevideo';

  /// GitHub repository name.
  static const repoName = 'divine-mobile';

  /// Divine's App Store id.
  static const appStoreId = '6747959501';

  /// The relay Zapstore reads its listings from.
  static final Uri zapstoreRelay = Uri.parse('wss://relay.zapstore.dev');

  /// The app's id in Zapstore, which is its Android application id.
  static const zapstoreAppId = 'co.openvine.app';

  /// The public key Divine publishes its Zapstore releases with.
  static const zapstorePublisher =
      'c4a39f1291291d452405cd8ddd798c4a29a3858c52cd0d843f1f6852cf17682e';

  /// How long a version lookup may take before it counts as failed.
  static const requestTimeout = Duration(seconds: 10);

  /// Duration to cache the result of a version check.
  static const cacheTtl = Duration(hours: 24);

  /// Regex to extract minimum_version from release body HTML comment.
  static final minimumVersionPattern = RegExp(
    r'<!--\s*minimum_version:\s*([\d.]+)\s*-->',
  );

  /// Regex to extract bold items from Markdown bullet points.
  /// Matches lines like: `- **Resumable uploads** — description`
  static final highlightPattern = RegExp(
    r'^\s*[-*]\s+\*\*([^*]+)\*\*',
    multiLine: true,
  );
}
