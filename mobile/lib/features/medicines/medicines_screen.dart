import 'package:flutter/material.dart';
import '../../core/accessibility/accessibility_controller.dart';
import '../../core/localization/localization_service.dart';
import '../../core/voice/voice_service.dart';
import '../../models/medicine_model.dart';
import '../../repositories/medicine_repository.dart';

class MedicinesScreen extends StatefulWidget {
  final String patientId;
  final MedicineRepository medicineRepo;
  final LocalizationService localization;
  final AccessibilityController accessibility;
  final VoiceService voiceService;

  const MedicinesScreen({
    super.key,
    required this.patientId,
    required this.medicineRepo,
    required this.localization,
    required this.accessibility,
    required this.voiceService,
  });

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  List<MedicineModel> _medicines = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.medicineRepo.listMedicines(widget.patientId);
    if (mounted) setState(() => _medicines = list);
  }

  Future<void> _showAddDialog() async {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '08:00');
    final instrCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.localization.t('add_medicine')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Medicine Name')),
              TextField(controller: dosageCtrl, decoration: const InputDecoration(labelText: 'Dosage Text (as prescribed)')),
              TextField(controller: timeCtrl, decoration: const InputDecoration(labelText: 'Time (HH:MM)')),
              TextField(controller: instrCtrl, decoration: const InputDecoration(labelText: 'Instructions (Optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await widget.medicineRepo.addMedicine(
                patientId: widget.patientId,
                name: nameCtrl.text.trim(),
                dosageText: dosageCtrl.text.trim().isEmpty ? 'As directed' : dosageCtrl.text.trim(),
                scheduleTime: timeCtrl.text.trim(),
                instructions: instrCtrl.text.trim().isEmpty ? null : instrCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localization.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('medicine'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: Text(t('add_medicine')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            color: Color(0xFFFFFBEB),
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Note: SmritiNER only reminds you of medicine schedules entered by you or your caretaker. It does not prescribe medicines.',
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_medicines.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No medicine reminders yet. Tap Add Medicine below.', textAlign: TextAlign.center),
            ),
          ..._medicines.map(
            (m) => Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('💊 ${m.scheduleTime} — ${m.name}', style: Theme.of(context).textTheme.titleLarge),
                        IconButton(
                          icon: const Icon(Icons.volume_up_rounded),
                          onPressed: () => widget.voiceService.speak(
                            '${m.name}, ${m.dosageText} at ${m.scheduleTime}',
                            languageCode: widget.accessibility.languageCode,
                            enabled: widget.accessibility.voiceEnabled,
                          ),
                        ),
                      ],
                    ),
                    Text('${m.dosageText} • Status: ${m.todayStatus.toUpperCase()}'),
                    if (m.instructions != null) Text(m.instructions!),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            await widget.medicineRepo.markStatus(medicine: m, status: 'completed');
                            await _load();
                          },
                          child: Text(t('completed')),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () async {
                            await widget.medicineRepo.markStatus(medicine: m, status: 'snoozed');
                            await _load();
                          },
                          child: Text(t('snoozed')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
