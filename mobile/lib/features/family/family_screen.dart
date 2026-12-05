import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/accessibility/accessibility_controller.dart';
import '../../core/localization/localization_service.dart';
import '../../core/voice/voice_service.dart';
import '../../models/family_member_model.dart';
import '../../repositories/family_repository.dart';

class FamilyScreen extends StatefulWidget {
  final String patientId;
  final FamilyRepository familyRepo;
  final LocalizationService localization;
  final AccessibilityController accessibility;
  final VoiceService voiceService;

  const FamilyScreen({
    super.key,
    required this.patientId,
    required this.familyRepo,
    required this.localization,
    required this.accessibility,
    required this.voiceService,
  });

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  List<FamilyMemberModel> _members = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.familyRepo.listMembers(widget.patientId);
    if (mounted) setState(() => _members = list);
  }

  Future<void> _showAddDialog() async {
    final nameCtrl = TextEditingController();
    final relCtrl = TextEditingController();
    final nickCtrl = TextEditingController();
    String? pickedPhoto;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(widget.localization.t('add_family')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name (e.g. Rina)')),
                TextField(controller: relCtrl, decoration: const InputDecoration(labelText: 'Relationship (e.g. Daughter)')),
                TextField(controller: nickCtrl, decoration: const InputDecoration(labelText: 'Nickname (Optional)')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
                    if (file != null) setDialogState(() => pickedPhoto = file.path);
                  },
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(pickedPhoto == null ? 'Choose Private Photo' : 'Photo Selected'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || relCtrl.text.trim().isEmpty) return;
                await widget.familyRepo.addMember(
                  patientId: widget.patientId,
                  name: nameCtrl.text.trim(),
                  relationshipLabel: relCtrl.text.trim(),
                  nickname: nickCtrl.text.trim().isEmpty ? null : nickCtrl.text.trim(),
                  localPhotoPath: pickedPhoto,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localization.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('my_family'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.person_add_rounded),
        label: Text(t('add_family')),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _members.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemBuilder: (context, index) {
          final m = _members[index];
          final hasPhoto = m.localPhotoPath != null && File(m.localPhotoPath!).existsSync();
          return Card(
            child: InkWell(
              onTap: () => widget.voiceService.speak(
                '${m.name}, your ${m.relationshipLabel}',
                languageCode: widget.accessibility.languageCode,
                enabled: widget.accessibility.voiceEnabled,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasPhoto)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(File(m.localPhotoPath!), height: 92, width: 92, fit: BoxFit.cover),
                      )
                    else
                      const CircleAvatar(radius: 40, child: Icon(Icons.person_rounded, size: 42)),
                    const SizedBox(height: 10),
                    Text(m.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    Text(m.relationshipLabel, style: const TextStyle(fontSize: 16), textAlign: TextAlign.center),
                    if (m.nickname != null) Text('“${m.nickname}”', style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
