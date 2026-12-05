import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/accessibility/accessibility_controller.dart';
import '../../../core/voice/voice_service.dart';
import '../../../models/dda_profile_model.dart';
import '../../../repositories/game_repository.dart';

enum _RecallPhase { show, recall, done }

class AuditoryRecallScreen extends StatefulWidget {
  final String patientId;
  final GameRepository gameRepo;
  final AccessibilityController accessibility;
  final VoiceService voiceService;

  const AuditoryRecallScreen({
    super.key,
    required this.patientId,
    required this.gameRepo,
    required this.accessibility,
    required this.voiceService,
  });

  @override
  State<AuditoryRecallScreen> createState() => _AuditoryRecallScreenState();
}

class _AuditoryRecallScreenState extends State<AuditoryRecallScreen> {
  DdaProfileModel? _profile;
  List<Map<String, dynamic>> _allItems = [];
  List<Map<String, dynamic>> _targets = [];
  final Set<String> _selectedIds = {};
  _RecallPhase _phase = _RecallPhase.show;
  late DateTime _startedAt;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _init();
  }

  Future<void> _init() async {
    final profile = await widget.gameRepo.getActiveProfile(widget.patientId, 'auditory_recall');
    final raw = await rootBundle.loadString('assets/content/recall_items.json');
    final items = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    items.shuffle(Random());
    final seqLen = profile.sequenceLength.clamp(2, items.length);
    final targets = items.take(seqLen).toList();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _allItems = items;
      _targets = targets;
    });
    _speakTargets();
  }

  Future<void> _speakTargets() async {
    final spoken = _targets.map((e) => e['label'] as String).join(', ');
    await widget.voiceService.speak(
      'Remember these items: $spoken',
      languageCode: widget.accessibility.languageCode,
      enabled: widget.accessibility.voiceEnabled,
    );
  }

  Future<void> _submitRecall() async {
    final targetIds = _targets.map((e) => e['id'] as String).toSet();
    final hits = _selectedIds.intersection(targetIds).length;
    final accuracy = ((hits / targetIds.length) * 100.0).clamp(0.0, 100.0);
    final duration = DateTime.now().toUtc().difference(_startedAt).inSeconds;
    await widget.gameRepo.saveSessionAndAdjustDda(
      patientId: widget.patientId,
      gameSlug: 'auditory_recall',
      difficulty: _profile?.difficulty ?? DifficultyLevel.BEGINNER,
      durationSeconds: duration,
      attempts: _selectedIds.length.clamp(1, 50),
      accuracy: accuracy,
      score: accuracy,
      languageCode: widget.accessibility.languageCode,
    );
    if (mounted) setState(() => _phase = _RecallPhase.done);
  }

  @override
  Widget build(BuildContext context) {
    if (_targets.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (_phase == _RecallPhase.done) {
      final targetIds = _targets.map((e) => e['id'] as String).toSet();
      final hits = _selectedIds.intersection(targetIds).length;
      return Scaffold(
        appBar: AppBar(title: const Text('Object & Auditory Recall')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.stars_rounded, size: 72, color: Colors.orange),
              const SizedBox(height: 16),
              Text('You recalled $hits of ${targetIds.length} items!', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Games')),
            ],
          ),
        ),
      );
    }

    if (_phase == _RecallPhase.show) {
      return Scaffold(
        appBar: AppBar(title: const Text('Remember These Items')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Look and listen carefully:', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              ..._targets.map(
                (item) => Card(
                  child: ListTile(
                    leading: Text(item['icon'] as String, style: const TextStyle(fontSize: 36)),
                    title: Text(item['label'] as String, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    subtitle: Text(item['spoken_cue'] as String),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _speakTargets,
                icon: const Icon(Icons.volume_up_rounded),
                label: const Text('Listen Again'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => setState(() => _phase = _RecallPhase.recall),
                child: const Text('I Am Ready to Recall'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Select ${_targets.length} Items You Saw')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: _allItems.map((item) {
                  final id = item['id'] as String;
                  final selected = _selectedIds.contains(id);
                  return InkWell(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedIds.remove(id);
                        } else if (_selectedIds.length < _targets.length) {
                          _selectedIds.add(id);
                        }
                      });
                    },
                    child: Card(
                      color: selected ? const Color(0xFFDBEAFE) : null,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(item['icon'] as String, style: const TextStyle(fontSize: 36)),
                          Text(item['label'] as String, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            ElevatedButton(
              onPressed: _selectedIds.length == _targets.length ? _submitRecall : null,
              child: const Text('Submit Recall'),
            ),
          ],
        ),
      ),
    );
  }
}
