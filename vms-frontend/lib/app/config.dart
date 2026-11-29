/// Immutable application configuration for the VMS frontend.
///
/// Use [AppConfig.fromEnvironment] at app startup to resolve build-time values
/// such as `--dart-define=API_BASE_URL=http://your-server:8080`, or construct
/// [AppConfig] directly in tests and custom environments.
class AppConfig {
  /// Default backend URL used when `API_BASE_URL` is not provided or empty.
  static const String defaultBaseUrl = 'http://localhost:8080';

  /// Default timeout applied to HTTP requests.
  static const Duration defaultRequestTimeout = Duration(seconds: 10);

  /// Normalized base URL for the backend Spring Boot REST API (no trailing `/`).
  final String apiBaseUrl;

  /// Timeout duration for outbound HTTP requests.
  final Duration requestTimeout;

  const AppConfig({
    required this.apiBaseUrl,
    this.requestTimeout = defaultRequestTimeout,
  });

  /// Creates an [AppConfig] from compile-time `--dart-define` environment values.
  factory AppConfig.fromEnvironment() {
    const rawUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: defaultBaseUrl,
    );
    return AppConfig(
      apiBaseUrl: normalizeBaseUrl(rawUrl),
    );
  }

  /// Trims whitespace and removes any trailing slashes from [rawUrl],
  /// falling back to [defaultBaseUrl] if the result is empty.
  static String normalizeBaseUrl(String rawUrl) {
    final normalized = rawUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return normalized.isEmpty ? defaultBaseUrl : normalized;
  }

  /// Creates a copy of this configuration with optional overrides.
  AppConfig copyWith({
    String? apiBaseUrl,
    Duration? requestTimeout,
  }) {
    return AppConfig(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      requestTimeout: requestTimeout ?? this.requestTimeout,
    );
  }
}

