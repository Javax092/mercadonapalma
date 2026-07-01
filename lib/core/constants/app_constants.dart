import 'package:flutter/foundation.dart';

class AppConstants {
  static const environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const _configuredPocketBaseUrl = String.fromEnvironment(
    'POCKETBASE_URL',
    defaultValue: '',
  );

  static final pocketBaseUrl = _resolvePocketBaseUrl();

  static const appName = 'Mercado na Palma da Mão';

  static String _resolvePocketBaseUrl() {
    const fallback = kIsWeb ? 'http://localhost:8090' : 'http://10.0.2.2:8090';
    final value = _configuredPocketBaseUrl.trim().isEmpty
        ? fallback
        : _configuredPocketBaseUrl.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('POCKETBASE_URL inválida para $environment.');
    }
    if (!kIsWeb && const {'localhost', '127.0.0.1', '::1'}.contains(uri.host)) {
      throw StateError(
        'POCKETBASE_URL não pode usar localhost em builds mobile.',
      );
    }
    if (environment != 'development' && uri.scheme != 'https') {
      throw StateError(
        'POCKETBASE_URL deve usar HTTPS em homologação e produção.',
      );
    }
    return uri.toString();
  }
}
