import 'package:flutter/material.dart';
import '../../core/accessibility/accessibility_controller.dart';
import '../../core/localization/localization_service.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/voice/voice_service.dart';
import '../../models/medicine_model.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../repositories/medicine_repository.dart';
import '../../repositories/task_repository.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/reminder_banner.dart';

class PatientHomeScreen extends StatefulWidget {
  final UserModel user;
  final LocalizationService localization;
  final AccessibilityController accessibility;
  final VoiceService voiceService;
  final MedicineRepository medicineRepo;
  final TaskRepository taskRepo;
  final SyncEngine syncEngine;
  final VoidCallback onOpenGames;
  final VoidCallback onOpenMedicines;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenFamily;
  final VoidCallback onOpenChatbot;
  final VoidCallback onOpenSettings;

  const PatientHomeScreen({
    super.key,
    required this.user,
    required this.localization,
    required this.accessibility,
    required this.voiceService,
    required this.medicineRepo,
    required this.taskRepo,
    required this.syncEngine,
    required this.onOpenGames,
    required this.onOpenMedicines,
    required this.onOpenTasks,
    required this.onOpenFamily,
    required this.onOpenChatbot,
    required this.onOpenSettings,
  });

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  MedicineModel? _nextMedicine;
  TaskModel? _nextTask;
  int _pendingSync = 0;

  @override
  void initState() {
    super.initState();
    _refreshSummary();
  }

  Future<void> _refreshSummary() async {
    final pid = widget.user.patientId ?? widget.user.id;
    final meds = await widget.medicineRepo.listMedicines(pid);
    final tasks = await widget.taskRepo.listTasks(pid);
    final pending = await widget.syncEngine.pendingCount();
    if (!mounted) return;
    setState(() {
      _nextMedicine = meds.where((m) => m.todayStatus == 'pending').firstOrNull ?? meds.firstOrNull;
      _nextTask = tasks.where((t) => t.status == 'pending').firstOrNull ?? tasks.firstOrNull;
      _pendingSync = pending;
    });
  }

  Future<void> _triggerSync() async {
    await widget.syncEngine.syncPending(patientId: widget.user.patientId);
    await _refreshSummary();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localization.t;
    final greeting = '${t('greeting')}, ${widget.user.fullName.split(' ').first}';

    return Scaffold(
      appBar: AppBar(
        title: Text(t('app_name')),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 30),
            tooltip: t('voice_feedback'),
            onPressed: () {
              final medText = _nextMedicine != null
                  ? '${t('next_medicine')}: ${_nextMedicine!.name} at ${_nextMedicine!.scheduleTime}.'
                  : '';
              widget.voiceService.speak(
                '$greeting. $medText',
                languageCode: widget.accessibility.languageCode,
                enabled: widget.accessibility.voiceEnabled,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshSummary,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(greeting, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 10),
            OfflineSyncBanner(
              pendingCount: _pendingSync,
              offlineMessage: t('offline_saved'),
              syncedMessage: t('synced_ok'),
              onSyncTap: _triggerSync,
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('todays_reminders'), style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      '💊 ${t('next_medicine')}: ${_nextMedicine != null ? "${_nextMedicine!.name} (${_nextMedicine!.scheduleTime})" : "None scheduled"}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '✓ ${t('next_task')}: ${_nextTask != null ? "${_nextTask!.title} (${_nextTask!.taskTime})" : "None scheduled"}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.02,
              children: [
                AccessibleActionCard(
                  label: t('play_games'),
                  icon: Icons.sports_esports_rounded,
                  color: const Color(0xFF14539A),
                  onTap: widget.onOpenGames,
                ),
                AccessibleActionCard(
                  label: t('medicine'),
                  icon: Icons.medication_rounded,
                  color: const Color(0xFF0F766E),
                  onTap: () async {
                    widget.onOpenMedicines();
                    await _refreshSummary();
                  },
                ),
                AccessibleActionCard(
                  label: t('my_tasks'),
                  icon: Icons.check_circle_rounded,
                  color: const Color(0xFFB45309),
                  onTap: () async {
                    widget.onOpenTasks();
                    await _refreshSummary();
                  },
                ),
                AccessibleActionCard(
                  label: t('my_family'),
                  icon: Icons.family_restroom_rounded,
                  color: const Color(0xFF7C3AED),
                  onTap: widget.onOpenFamily,
                ),
                AccessibleActionCard(
                  label: t('help_chatbot'),
                  icon: Icons.chat_bubble_rounded,
                  color: const Color(0xFF0369A1),
                  onTap: widget.onOpenChatbot,
                ),
                AccessibleActionCard(
                  label: t('settings'),
                  icon: Icons.settings_rounded,
                  color: const Color(0xFF334155),
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
