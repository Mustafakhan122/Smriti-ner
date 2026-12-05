/// Application-wide constants for SmritiNER mobile client.
class AppConstants {
  static const String defaultApiBaseUrl = 'http://10.0.2.2:8000';
  static const String localDbName = 'smriti_ner_local.db';
  static const int localDbVersion = 1;

  static const List<String> supportedLanguages = ['en', 'as', 'bn', 'mni'];

  static const String nonDiagnosticNotice =
      'SmritiNER supports daily activities and memory practice. '
      'It is not a medical diagnostic tool.';
}
