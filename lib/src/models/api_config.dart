/// Network settings for one flavor.
final class ApiConfig {
  /// The validated API base URL, with any trailing slashes removed.
  ///
  /// Always `http` or `https`, always has a host, and never carries user info,
  /// a query string or a fragment.
  final Uri baseUrl;

  /// How long a request may take before it is considered failed.
  ///
  /// This is a value for your HTTP client to read; this package does not
  /// perform any requests itself.
  final Duration timeout;

  /// Creates network settings from a raw [baseUrl] string.
  ///
  /// Throws an [ArgumentError] if [baseUrl] is not an absolute `http`/`https`
  /// URL with a host, or if [timeout] is not greater than zero.
  ApiConfig({
    required String baseUrl,
    this.timeout = const Duration(seconds: 30),
  }) : baseUrl = _parseAndValidateUrl(baseUrl) {
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'must be greater than zero',
      );
    }
  }

  static Uri _parseAndValidateUrl(String rawUrl) {
    final trimmed = rawUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !const ['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.hasQuery) {
      throw ArgumentError.value(
        rawUrl,
        'baseUrl',
        'must be an absolute http:// or https:// URL with a host and no '
            'credentials, query string or fragment',
      );
    }
    return uri;
  }

  @override
  String toString() => 'ApiConfig($baseUrl, timeout: $timeout)';
}
