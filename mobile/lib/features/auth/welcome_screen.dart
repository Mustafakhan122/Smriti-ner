import 'package:flutter/material.dart';
import '../../core/localization/localization_service.dart';

class WelcomeScreen extends StatelessWidget {
  final LocalizationService localization;
  final VoidCallback onLogin;
  final VoidCallback onSignup;

  const WelcomeScreen({
    super.key,
    required this.localization,
    required this.onLogin,
    required this.onSignup,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.elderly_rounded, size: 88, color: Color(0xFF14539A)),
              const SizedBox(height: 20),
              Text(
                localization.t('welcome_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                localization.t('welcome_subtitle'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 36),
              ElevatedButton.icon(
                onPressed: onSignup,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 28),
                label: Text(localization.t('signup')),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onLogin,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 58),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                icon: const Icon(Icons.login_rounded, size: 28),
                label: Text(
                  localization.t('login'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                localization.t('non_diagnostic_note'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
