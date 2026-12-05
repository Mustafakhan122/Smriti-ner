import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smriti_ner/core/accessibility/accessibility_controller.dart';
import 'package:smriti_ner/core/localization/localization_service.dart';
import 'package:smriti_ner/core/theme/app_theme.dart';
import 'package:smriti_ner/features/games/games_hub_screen.dart';

void main() {
  test('AccessibilityController updates text size, high contrast, and reduce motion', () {
    final acc = AccessibilityController();
    expect(acc.textScalePreset, TextScalePreset.large);
    acc.increaseTextSize();
    expect(acc.textScalePreset, TextScalePreset.extraLarge);
    acc.setHighContrast(true);
    acc.setReduceMotion(true);
    final theme = AppTheme.build(acc);
    expect(theme.scaffoldBackgroundColor, Colors.black);
  });

  testWidgets('GamesHubScreen displays all four core cognitive games', (tester) async {
    final loc = LocalizationService();
    loc.loadPackFromJson('en', '{"word_puzzle":"Word Puzzle","family_guess":"Guess My Family Member","memory_match":"Memory Matching","auditory_recall":"Object & Auditory Recall","play_games":"Play Games"}');

    await tester.pumpWidget(
      MaterialApp(
        home: GamesHubScreen(
          localization: loc,
          onWordPuzzle: () {},
          onFamilyGuess: () {},
          onMemoryMatch: () {},
          onAuditoryRecall: () {},
        ),
      ),
    );

    expect(find.text('Word Puzzle'), findsOneWidget);
    expect(find.text('Guess My Family Member'), findsOneWidget);
    expect(find.text('Memory Matching'), findsOneWidget);
    expect(find.text('Object & Auditory Recall'), findsOneWidget);
  });
}
