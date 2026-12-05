import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/accessibility/accessibility_controller.dart';
import '../../../models/dda_profile_model.dart';
import '../../../repositories/game_repository.dart';

class _CardTile {
  final String itemId;
  final String label;
  final String icon;
  bool revealed = false;
  bool matched = false;

  _CardTile({required this.itemId, required this.label, required this.icon});
}

class MemoryMatchScreen extends StatefulWidget {
  final String patientId;
  final GameRepository gameRepo;
  final AccessibilityController accessibility;

  const MemoryMatchScreen({
    super.key,
    required this.patientId,
    required this.gameRepo,
    required this.accessibility,
  });

  @override
  State<MemoryMatchScreen> createState() => _MemoryMatchScreenState();
}

class _MemoryMatchScreenState extends State<MemoryMatchScreen> {
  DdaProfileModel? _profile;
  List<_CardTile> _cards = [];
  int? _firstIndex;
  int _attempts = 0;
  int _matchedPairs = 0;
  bool _busy = false;
  bool _finished = false;
  late DateTime _startedAt;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _init();
  }

  Future<void> _init() async {
    final profile = await widget.gameRepo.getActiveProfile(widget.patientId, 'memory_match');
    final raw = await rootBundle.loadString('assets/content/memory_items.json');
    final items = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    items.shuffle(Random());
    final pairsNeeded = ((profile.gridRows * profile.gridCols) ~/ 2).clamp(2, items.length);
    final selected = items.take(pairsNeeded).toList();

    final deck = <_CardTile>[];
    for (final it in selected) {
      deck.add(_CardTile(itemId: it['id'] as String, label: it['label'] as String, icon: it['icon'] as String));
      deck.add(_CardTile(itemId: it['id'] as String, label: it['label'] as String, icon: it['icon'] as String));
    }
    deck.shuffle(Random());

    if (mounted) {
      setState(() {
        _profile = profile;
        _cards = deck;
      });
    }
  }

  Future<void> _tapCard(int index) async {
    if (_busy || _cards[index].revealed || _cards[index].matched) return;
    setState(() => _cards[index].revealed = true);

    if (_firstIndex == null) {
      _firstIndex = index;
      return;
    }

    _attempts++;
    final prevIdx = _firstIndex!;
    _firstIndex = null;

    if (_cards[prevIdx].itemId == _cards[index].itemId) {
      setState(() {
        _cards[prevIdx].matched = true;
        _cards[index].matched = true;
        _matchedPairs++;
      });
      if (_matchedPairs * 2 == _cards.length) {
        await _complete();
      }
    } else {
      _busy = true;
      await Future<void>.delayed(Duration(milliseconds: widget.accessibility.reduceMotion ? 350 : 750));
      if (!mounted) return;
      setState(() {
        _cards[prevIdx].revealed = false;
        _cards[index].revealed = false;
        _busy = false;
      });
    }
  }

  Future<void> _complete() async {
    final totalPairs = _cards.length ~/ 2;
    final accuracy = ((totalPairs / _attempts.clamp(1, 999)) * 100.0).clamp(0.0, 100.0);
    final duration = DateTime.now().toUtc().difference(_startedAt).inSeconds;
    await widget.gameRepo.saveSessionAndAdjustDda(
      patientId: widget.patientId,
      gameSlug: 'memory_match',
      difficulty: _profile?.difficulty ?? DifficultyLevel.BEGINNER,
      durationSeconds: duration,
      attempts: _attempts,
      accuracy: accuracy,
      score: accuracy,
      languageCode: widget.accessibility.languageCode,
    );
    if (mounted) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_cards.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: const Text('Memory Matching')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_rounded, size: 72, color: Colors.teal),
              const SizedBox(height: 16),
              Text('All pairs matched!', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text('Attempts: $_attempts', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Games')),
            ],
          ),
        ),
      );
    }

    final cols = _profile?.gridCols ?? 2;
    return Scaffold(
      appBar: AppBar(title: Text('Memory Match (${_profile?.difficulty.name ?? "BEGINNER"})')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          itemCount: _cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemBuilder: (context, index) {
            final tile = _cards[index];
            final open = tile.revealed || tile.matched;
            return InkWell(
              onTap: () => _tapCard(index),
              borderRadius: BorderRadius.circular(18),
              child: Card(
                color: tile.matched ? const Color(0xFFD1FAE5) : null,
                child: Center(
                  child: open
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(tile.icon, style: const TextStyle(fontSize: 38)),
                            Text(tile.label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        )
                      : const Text('?', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
