import 'package:flutter/material.dart';
import '../../core/localization/localization_service.dart';
import '../../models/task_model.dart';
import '../../repositories/task_repository.dart';

class TasksScreen extends StatefulWidget {
  final String patientId;
  final TaskRepository taskRepo;
  final LocalizationService localization;

  const TasksScreen({
    super.key,
    required this.patientId,
    required this.taskRepo,
    required this.localization,
  });

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  List<TaskModel> _tasks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.taskRepo.listTasks(widget.patientId);
    if (mounted) setState(() => _tasks = list);
  }

  Future<void> _showAddDialog() async {
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '09:00');
    final today = DateTime.now().toIso8601String().substring(0, 10);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.localization.t('add_task')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Task Name (e.g. Morning Walk)')),
            TextField(controller: timeCtrl, decoration: const InputDecoration(labelText: 'Time (HH:MM)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              await widget.taskRepo.addTask(
                patientId: widget.patientId,
                title: titleCtrl.text.trim(),
                taskDate: today,
                taskTime: timeCtrl.text.trim(),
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
      appBar: AppBar(title: Text(t('my_tasks'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: Text(t('add_task')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No daily tasks yet. Tap Add Task below.', textAlign: TextAlign.center),
            ),
          ..._tasks.map(
            (task) => Card(
              child: CheckboxListTile(
                value: task.status == 'completed',
                title: Text(task.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                subtitle: Text('${task.taskDate} at ${task.taskTime} • ${task.status.toUpperCase()}'),
                onChanged: (checked) async {
                  await widget.taskRepo.updateStatus(task, checked == true ? 'completed' : 'pending');
                  await _load();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
