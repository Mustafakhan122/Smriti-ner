import 'package:flutter/material.dart';
import '../../core/localization/localization_service.dart';
import '../../widgets/accessible_button.dart';

class GamesHubScreen extends StatelessWidget {
  final LocalizationService localization;
  final VoidCallback onWordPuzzle;
  final VoidCallback onFamilyGuess;
  final VoidCallback onMemoryMatch;
  final VoidCallback onAuditoryRecall;

  const GamesHubScreen({
    super.key,
    required this.localization,
    required this.onWordPuzzle,
    required this.onFamilyGuess,
    required this.onMemoryMatch,
    required this.onAuditoryRecall,
  });

  @override
  Widget build(BuildContext context) {
    final t = localization.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('play_games'))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            AccessibleActionCard(
              label: t('word_puzzle'),
              icon: Icons.abc_rounded,
              color: const Color(0xFF14539A),
              onTap: onWordPuzzle,
            ),
            AccessibleActionCard(
              label: t('family_guess'),
              icon: Icons.face_retouching_natural_rounded,
              color: const Color(0xFF7C3AED),
              onTap: onFamilyGuess,
            ),
            AccessibleActionCard(
              label: t('memory_match'),
              icon: Icons.grid_view_rounded,
              color: const Color(0xFF0F766E),
              onTap: onMemoryMatch,
            ),
            AccessibleActionCard(
              label: t('auditory_recall'),
              icon: Icons.hearing_rounded,
              color: const Color(0xFFB45309),
              onTap: onAuditoryRecall,
            ),
          ],
        ),
      ),
    );
  }
}
