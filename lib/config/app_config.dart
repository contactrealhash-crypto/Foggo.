/// Compile-time configuration for the FOGGO Flutter Web application.
///
/// Server secrets such as `RESTORATION_API_TOKEN` must NEVER be passed to or
/// stored in the Flutter Web client.
class AppConfig {
  const AppConfig._();

  /// Optional API origin passed at build time via
  /// `--dart-define=FOGGO_API_BASE_URL=...`.
  ///
  /// When empty, requests target the same origin (recommended when serving the
  /// Flutter build via Cloudflare Workers Static Assets alongside `foggo-api`).
  static const String apiBaseUrl = String.fromEnvironment(
    'FOGGO_API_BASE_URL',
    defaultValue: '',
  );

  /// Maximum upload size in bytes (10 MiB), matching the Worker API limit.
  static const int maxUploadBytes = 10 * 1024 * 1024;

  /// Supported input MIME types.
  static const List<String> allowedMimeTypes = <String>[
    'image/jpeg',
    'image/png',
    'image/webp',
  ];

  /// Supported file extensions.
  static const List<String> allowedExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
}
