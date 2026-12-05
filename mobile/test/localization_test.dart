import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smriti_ner/core/localization/localization_service.dart';

void main() {
  test('LocalizationService loads English and Assamese packs and switches dynamically', () {
    final service = LocalizationService();
    final enJson = File('assets/lang/en.json').readAsStringSync();
    final asJson = File('assets/lang/as.json').readAsStringSync();

    service.loadPackFromJson('en', enJson);
    service.loadPackFromJson('as', asJson);

    expect(service.t('play_games'), 'Play Games');
    service.loadPack('as');
    expect(service.t('play_games'), 'খেল খেলক');
  });
}
