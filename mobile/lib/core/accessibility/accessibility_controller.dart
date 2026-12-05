import 'package:flutter/foundation.dart';

enum TextScalePreset { small, medium, large, extraLarge }

/// Manages patient accessibility preferences: text size, high contrast, reduce motion, and voice.
class AccessibilityController extends ChangeNotifier {
  TextScalePreset _textScalePreset = TextScalePreset.large;
  bool _highContrast = false;
  bool _reduceMotion = false;
  bool _voiceEnabled = true;
  String _languageCode = 'en';

  TextScalePreset get textScalePreset => _textScalePreset;
  bool get highContrast => _highContrast;
  bool get reduceMotion => _reduceMotion;
  bool get voiceEnabled => _voiceEnabled;
  String get languageCode => _languageCode;

  double get textScaleFactor {
    switch (_textScalePreset) {
      case TextScalePreset.small:
        return 0.9;
      case TextScalePreset.medium:
        return 1.05;
      case TextScalePreset.large:
        return 1.25;
      case TextScalePreset.extraLarge:
        return 1.45;
    }
  }

  String get textScaleLabel {
    switch (_textScalePreset) {
      case TextScalePreset.small:
        return 'Small';
      case TextScalePreset.medium:
        return 'Medium';
      case TextScalePreset.large:
        return 'Large';
      case TextScalePreset.extraLarge:
        return 'Extra Large';
    }
  }

  void setTextScalePreset(TextScalePreset preset) {
    _textScalePreset = preset;
    notifyListeners();
  }

  void increaseTextSize() {
    final next = (_textScalePreset.index + 1).clamp(0, TextScalePreset.values.length - 1);
    _textScalePreset = TextScalePreset.values[next];
    notifyListeners();
  }

  void decreaseTextSize() {
    final prev = (_textScalePreset.index - 1).clamp(0, TextScalePreset.values.length - 1);
    _textScalePreset = TextScalePreset.values[prev];
    notifyListeners();
  }

  void setHighContrast(bool enabled) {
    _highContrast = enabled;
    notifyListeners();
  }

  void setReduceMotion(bool enabled) {
    _reduceMotion = enabled;
    notifyListeners();
  }

  void setVoiceEnabled(bool enabled) {
    _voiceEnabled = enabled;
    notifyListeners();
  }

  void setLanguage(String code) {
    _languageCode = code;
    notifyListeners();
  }
}
