import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Configurable NER localization loader backed by JSON language packs.
class LocalizationService extends ChangeNotifier {
  final Map<String, Map<String, String>> _packs = {};
  final Map<String, Map<String, dynamic>> _meta = {};
  String _currentLanguage = 'en';

  String get currentLanguage => _currentLanguage;

  static const Map<String, String> languageDisplayNames = {
    'en': 'English',
    'as': 'অসমীয়া (Assamese - Starter)',
    'bn': 'বাংলা (Bengali - Starter)',
    'mni': 'মৈতৈলোন্ (Manipuri - Starter)',
  };

  /// Load a language pack from Flutter assets or inject directly in tests.
  Future<void> loadPack(String langCode) async {
    if (!_packs.containsKey(langCode)) {
      try {
        final raw = await rootBundle.loadString('assets/lang/$langCode.json');
        loadPackFromJson(langCode, raw);
      } catch (_) {
        if (langCode != 'en' && !_packs.containsKey('en')) {
          final rawEn = await rootBundle.loadString('assets/lang/en.json');
          loadPackFromJson('en', rawEn);
        }
      }
    }
    _currentLanguage = langCode;
    notifyListeners();
  }

  void loadPackFromJson(String langCode, String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final strings = <String, String>{};
    decoded.forEach((key, value) {
      if (key == '_meta' && value is Map<String, dynamic>) {
        _meta[langCode] = value;
      } else if (value is String) {
        strings[key] = value;
      }
    });
    _packs[langCode] = strings;
  }

  Map<String, dynamic>? getMeta(String langCode) => _meta[langCode];

  String t(String key) {
    return _packs[_currentLanguage]?[key] ?? _packs['en']?[key] ?? key;
  }
}
