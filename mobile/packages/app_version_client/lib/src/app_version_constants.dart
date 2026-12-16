/// Constants for the GitHub Releases and App Store lookup APIs.
abstract class AppVersionConstants {
  /// GitHub repository owner.
  static const repoOwner = 'divinevideo';

  /// GitHub repository name.
  static const repoName = 'divine-mobile';

  /// Divine's App Store id.
  static const appStoreId = '6747959501';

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
