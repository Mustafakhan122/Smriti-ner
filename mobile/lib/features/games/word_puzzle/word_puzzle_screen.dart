import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/accessibility/accessibility_controller.dart';
import '../../../core/voice/voice_service.dart';
import '../../../models/dda_profile_model.dart';
import '../../../repositories/game_repository.dart';

class WordPuzzleScreen extends StatefulWidget {
  final String patientId;
  final GameRepository gameRepo;
  final AccessibilityController accessibility;
  final VoiceService voiceService;

  const WordPuzzleScreen({
    super.key,
    required this.patientId,
    required this.gameRepo,
    required this.accessibility,
    required this.voiceService,
  });

  @override
  State<WordPuzzleScreen> createState() => _WordPuzzleScreenState();
}

class _WordPuzzleScreenState extends State<WordPuzzleScreen> {
  DdaProfileModel? _profile;
  List<Map<String, dynamic>> _words = [];
  int _roundIndex = 0;
  int _correctCount = 0;
  int _attempts = 0;
  List<String> _scrambledLetters = [];
  List<String> _chosenLetters = [];
  late DateTime _startedAt;
  bool _finished = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _initGame();
  }

  Future<void> _initGame() async {
    final profile = await widget.gameRepo.getActiveProfile(widget.patientId, 'word_puzzle');
    final raw = await rootBundle.loadString('assets/content/word_packs.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final lang = widget.accessibility.languageCode;
    final pack = (decoded[lang] as List<dynamic>?) ?? (decoded['en'] as List<dynamic>);
    final list = pack.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    list.shuffle(Random());

    setState(() {
      _profile = profile;
      _words = list.take(profile.rounds.clamp(1, list.length)).toList();
    });
    _prepareRound();
  }

  void _prepareRound() {
    if (_words.isEmpty || _roundIndex >= _words.length) return;
    final word = _words[_roundIndex]['word'] as String;
    final chars = word.characters.toList();
    final shuffled = List<String>.from(chars)..shuffle(Random());
    setState(() {
      _scrambledLetters = shuffled;
      _chosenLetters = [];
      _feedback = null;
    });
  }

  void _pickLetter(int idx) {
    setState(() {
      _chosenLetters.add(_scrambledLetters.removeAt(idx));
    });
  }

  void _undoLetter() {
    if (_chosenLetters.isEmpty) return;
    setState(() {
      _scrambledLetters.add(_chosenLetters.removeLast());
    });
  }

  Future<void> _checkWord() async {
    final target = _words[_roundIndex]['word'] as String;
    final guess = _chosenLetters.join();
    _attempts++;
    if (guess == target) {
      _correctCount++;
      widget.voiceService.speak(
        'Well done! $target',
        languageCode: widget.accessibility.languageCode,
        enabled: widget.accessibility.voiceEnabled,
      );
      if (_roundIndex + 1 >= _words.length) {
        await _finishGame();
      } else {
        setState(() {
          _roundIndex++;
          _feedback = 'Great job!';
        });
        _prepareRound();
      }
    } else {
      setState(() {
        _feedback = 'Let us try that word again.';
      });
      _prepareRound();
    }
  }

  Future<void> _finishGame() async {
    final total = _words.isEmpty ? 1 : _words.length;
    final accuracy = ((_correctCount / _attempts.clamp(1, 999)) * 100.0).clamp(0.0, 100.0);
    final score = (_correctCount / total) * 100.0;
    final duration = DateTime.now().toUtc().difference(_startedAt).inSeconds;
    await widget.gameRepo.saveSessionAndAdjustDda(
      patientId: widget.patientId,
      gameSlug: 'word_puzzle',
      difficulty: _profile?.difficulty ?? DifficultyLevel.BEGINNER,
      durationSeconds: duration,
      attempts: _attempts,
      accuracy: accuracy,
      score: score,
      languageCode: widget.accessibility.languageCode,
    );
    if (mounted) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_words.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: const Text('Word Puzzle')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emoji_events_rounded, size: 72, color: Colors.amber),
                const SizedBox(height: 16),
                Text('Session Saved!', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text('Words completed: $_correctCount / ${_words.length}', style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 24),
                ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Games')),
              ],
            ),
          ),
        ),
      );
    }

    final current = _words[_roundIndex];
    return Scaffold(
      appBar: AppBar(title: Text('Word Puzzle (${_roundIndex + 1}/${_words.length})')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Hint: ${current['hint']}', style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    IconButton.filled(
                      onPressed: () => widget.voiceService.speak(
                        current['hint'] as String,
                        languageCode: widget.accessibility.languageCode,
                        enabled: widget.accessibility.voiceEnabled,
                      ),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              minHeight: 72,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(width: 2, color: Theme.of(context).colorScheme.primary),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                children: _chosenLetters
                    .map((ch) => Chip(label: Text(ch, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: List.generate(_scrambledLetters.length, (i) {
                return ElevatedButton(
                  onPressed: () => _pickLetter(i),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(64, 64)),
                  child: Text(_scrambledLetters[i], style: const TextStyle(fontSize: 28)),
                );
              }),
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 16),
              Text(_feedback!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            ],
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _undoLetter,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                    child: const Text('Undo', style: TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _scrambledLetters.isEmpty ? _checkWord : null,
                    child: const Text('Check'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
