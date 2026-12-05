import 'package:flutter/material.dart';
import '../../core/accessibility/accessibility_controller.dart';
import '../../core/localization/localization_service.dart';
import '../../models/user_model.dart';

class SettingsScreen extends StatelessWidget {
  final UserModel user;
  final AccessibilityController accessibility;
  final LocalizationService localization;
  final VoidCallback onLogout;

  const SettingsScreen({
    super.key,
    required this.user,
    required this.accessibility,
    required this.localization,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final t = localization.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('settings'))),
      body: AnimatedBuilder(
        animation: accessibility,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (user.patientLinkCode != null)
              Card(
                child: ListTile(
                  title: const Text('Caretaker Link Code'),
                  subtitle: Text(
                    user.patientLinkCode!,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t('text_size')}: ${accessibility.textScaleLabel}', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ElevatedButton(onPressed: accessibility.decreaseTextSize, child: const Text('A -')),
                        const SizedBox(width: 12),
                        ElevatedButton(onPressed: accessibility.increaseTextSize, child: const Text('A +')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: SwitchListTile(
                title: Text(t('high_contrast'), style: Theme.of(context).textTheme.titleLarge),
                value: accessibility.highContrast,
                onChanged: accessibility.setHighContrast,
              ),
            ),
            Card(
              child: SwitchListTile(
                title: Text(t('reduce_motion'), style: Theme.of(context).textTheme.titleLarge),
                value: accessibility.reduceMotion,
                onChanged: accessibility.setReduceMotion,
              ),
            ),
            Card(
              child: SwitchListTile(
                title: Text(t('voice_feedback'), style: Theme.of(context).textTheme.titleLarge),
                value: accessibility.voiceEnabled,
                onChanged: accessibility.setVoiceEnabled,
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: accessibility.languageCode,
                  decoration: InputDecoration(labelText: t('language'), border: const OutlineInputBorder()),
                  items: LocalizationService.languageDisplayNames.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (lang) async {
                    if (lang == null) return;
                    accessibility.setLanguage(lang);
                    await localization.loadPack(lang);
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}
