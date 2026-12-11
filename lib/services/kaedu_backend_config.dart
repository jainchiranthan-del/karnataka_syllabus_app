import 'package:flutter/foundation.dart';

class KaEduBackendConfig {
  static const _configuredBaseUrl = String.fromEnvironment('KAEdu_BACKEND_URL');

  const KaEduBackendConfig._();

  static String get baseUrl {
    if (kIsWeb && kReleaseMode) {
      return Uri.base.origin;
    }
    if (_configuredBaseUrl.trim().isNotEmpty) {
      return _configuredBaseUrl.trim();
    }
    return kReleaseMode ? '' : 'http://localhost:3000';
  }

  static String normalizeStoredProvider(String? value) {
    if (value == null ||
        value == 'openai' ||
        value == 'custom' ||
        value == 'local') {
      return 'backend';
    }
    return value == 'backend' ? value : 'backend';
  }
}
