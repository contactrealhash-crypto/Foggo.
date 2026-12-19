/// Build-time client configuration for the FOGGO Flutter Web app.
///
/// Server-side secrets such as `RESTORATION_API_TOKEN` must NEVER be passed
/// into Flutter or embedded in client code.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    this.maxUploadBytes = 10 * 1024 * 1024,
  });

  factory AppConfig.fromEnvironment() {
    const rawBaseUrl = String.fromEnvironment(
      'FOGGO_API_BASE_URL',
      defaultValue: '',
    );
    final normalized = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return AppConfig(apiBaseUrl: normalized);
  }

  /// Base URL of the `foggo-api` Cloudflare Worker.
  ///
  /// When empty, requests use relative same-origin paths (for example when
  /// deployed behind Cloudflare Workers Static Assets).
  final String apiBaseUrl;

  /// Maximum allowed single image upload size in bytes (10 MiB).
  final int maxUploadBytes;

  Uri apiUri(String path, [Map<String, String>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    if (apiBaseUrl.isEmpty) {
      return Uri(
        path: cleanPath,
        queryParameters: queryParameters,
      );
    }
    final parsed = Uri.parse('$apiBaseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: queryParameters);
  }
}
