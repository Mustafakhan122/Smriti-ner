import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../models/user_model.dart';

class CaregiverMobileHomeScreen extends StatefulWidget {
  final UserModel user;
  final ApiClient apiClient;
  final VoidCallback onLogout;

  const CaregiverMobileHomeScreen({
    super.key,
    required this.user,
    required this.apiClient,
    required this.onLogout,
  });

  @override
  State<CaregiverMobileHomeScreen> createState() => _CaregiverMobileHomeScreenState();
}

class _CaregiverMobileHomeScreenState extends State<CaregiverMobileHomeScreen> {
  Map<String, dynamic>? _overview;
  List<dynamic> _patients = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ov = await widget.apiClient.getJson('/api/caretakers/overview') as Map<String, dynamic>;
      final pts = await widget.apiClient.getJson('/api/patients') as List<dynamic>;
      if (mounted) {
        setState(() {
          _overview = ov;
          _patients = pts;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Unable to reach server. Please check your internet connection.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Caretaker Overview'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Welcome, ${widget.user.fullName}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_error != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!))),
          if (_overview != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Patients: ${_overview!['total_patients']}'),
                    Text('Active Today: ${_overview!['active_today']}'),
                    Text('Games Played Today: ${_overview!['games_played_today']}'),
                    Text('Missed Reminders Today: ${_overview!['missed_reminders_today']}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text('Assigned Patients', style: Theme.of(context).textTheme.titleLarge),
          ..._patients.map((p) {
            final item = p as Map<String, dynamic>;
            return Card(
              child: ListTile(
                title: Text(item['full_name'] as String),
                subtitle: Text('Games today: ${item['games_played_today']} • Medicines: ${item['reminders_completed_today']}/${item['reminders_total_today']}'),
              ),
            );
          }),
        ],
      ),
    );
  }
}
