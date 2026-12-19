/// Runtime configuration for the FOGGO Flutter Web application.
///
/// Secrets are never stored in the Flutter client. Only the optional API base
/// URL (defaults to same-origin when hosted behind Cloudflare Workers Static
/// Assets) and upload validation bounds live here.
class AppConfig {
  const AppConfig({
    this.apiBaseUrl = _defaultApiBaseUrl,
    this.maxUploadBytes = defaultMaxUploadBytes,
  });

  static const String _defaultApiBaseUrl = String.fromEnvironment(
    'FOGGO_API_BASE_URL',
    defaultValue: '',
  );

  /// 10 MiB default upload bound matching the Worker API default.
  static const int defaultMaxUploadBytes = 10 * 1024 * 1024;

  static const List<String> allowedMimeTypes = <String>[
    'image/jpeg',
    'image/png',
    'image/webp',
  ];

  final String apiBaseUrl;
  final int maxUploadBytes;

  Uri resolveApiUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    if (apiBaseUrl.isEmpty) {
      return Uri(path: normalizedPath, queryParameters: queryParameters);
    }
    final trimmedBase = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    final parsed = Uri.parse('$trimmedBase$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: queryParameters);
  }
}
