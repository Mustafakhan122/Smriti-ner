import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/accessibility/accessibility_controller.dart';
import '../../../core/voice/voice_service.dart';
import '../../../models/dda_profile_model.dart';
import '../../../models/family_member_model.dart';
import '../../../repositories/family_repository.dart';
import '../../../repositories/game_repository.dart';

/// Game 2: Guess My Family Member — powered strictly by verified user/caretaker family data.
class FamilyGuessScreen extends StatefulWidget {
  final String patientId;
  final FamilyRepository familyRepo;
  final GameRepository gameRepo;
  final AccessibilityController accessibility;
  final VoiceService voiceService;

  const FamilyGuessScreen({
    super.key,
    required this.patientId,
    required this.familyRepo,
    required this.gameRepo,
    required this.accessibility,
    required this.voiceService,
  });

  @override
  State<FamilyGuessScreen> createState() => _FamilyGuessScreenState();
}

class _FamilyGuessScreenState extends State<FamilyGuessScreen> {
  DdaProfileModel? _profile;
  List<FamilyMemberModel> _members = [];
  int _round = 0;
  int _correct = 0;
  int _attempts = 0;
  List<String> _choices = [];
  bool _loading = true;
  bool _finished = false;
  late DateTime _startedAt;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _load();
  }

  Future<void> _load() async {
    final profile = await widget.gameRepo.getActiveProfile(widget.patientId, 'family_guess');
    final members = await widget.familyRepo.listMembers(widget.patientId);
    members.shuffle(Random());
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _members = members;
      _loading = false;
    });
    if (members.isNotEmpty) _prepareRound();
  }

  void _prepareRound() {
    final target = _members[_round % _members.length];
    final answer = '${target.name} (${target.relationshipLabel})';
    final pool = <String>{answer};
    for (final m in _members) {
      if (pool.length >= (_profile?.choicesCount ?? 4)) break;
      pool.add('${m.name} (${m.relationshipLabel})');
    }
    const fallbackRoles = ['Son', 'Daughter', 'Brother', 'Sister', 'Granddaughter', 'Friend'];
    for (final role in fallbackRoles) {
      if (pool.length >= (_profile?.choicesCount ?? 4)) break;
      if (!pool.any((p) => p.contains(role))) pool.add(role);
    }
    final list = pool.toList()..shuffle(Random());
    setState(() => _choices = list);
  }

  Future<void> _selectChoice(String choice) async {
    final target = _members[_round % _members.length];
    final expected = '${target.name} (${target.relationshipLabel})';
    _attempts++;
    if (choice == expected) {
      _correct++;
      widget.voiceService.speak(
        'Yes, that is ${target.name}, your ${target.relationshipLabel}.',
        languageCode: widget.accessibility.languageCode,
        enabled: widget.accessibility.voiceEnabled,
      );
    }

    final totalRounds = (_profile?.rounds ?? 4).clamp(1, max(1, _members.length));
    if (_round + 1 >= totalRounds) {
      final accuracy = ((_correct / _attempts.clamp(1, 999)) * 100.0).clamp(0.0, 100.0);
      final score = (_correct / totalRounds) * 100.0;
      final duration = DateTime.now().toUtc().difference(_startedAt).inSeconds;
      await widget.gameRepo.saveSessionAndAdjustDda(
        patientId: widget.patientId,
        gameSlug: 'family_guess',
        difficulty: _profile?.difficulty ?? DifficultyLevel.BEGINNER,
        durationSeconds: duration,
        attempts: _attempts,
        accuracy: accuracy,
        score: score,
        languageCode: widget.accessibility.languageCode,
      );
      if (mounted) setState(() => _finished = true);
    } else {
      setState(() => _round++);
      _prepareRound();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_members.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Guess My Family Member')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.family_restroom_rounded, size: 72),
                const SizedBox(height: 16),
                Text(
                  'Please add verified family members in "My Family" first so this game uses your real loved ones.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: const Text('Guess My Family Member')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_rounded, size: 72, color: Colors.purple),
              const SizedBox(height: 16),
              Text('Great job! $_correct correct', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Games')),
            ],
          ),
        ),
      );
    }

    final target = _members[_round % _members.length];
    final hasLocalPhoto = target.localPhotoPath != null && File(target.localPhotoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('Who is this?')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Card(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasLocalPhoto)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(target.localPhotoPath!), height: 180, width: 180, fit: BoxFit.cover),
                      )
                    else
                      const CircleAvatar(radius: 56, child: Icon(Icons.person_rounded, size: 60)),
                    const SizedBox(height: 12),
                    if (target.pronunciationHint != null)
                      Text('Hint: ${target.pronunciationHint}', style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ..._choices.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ElevatedButton(
                  onPressed: () => _selectChoice(c),
                  child: Text(c),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
