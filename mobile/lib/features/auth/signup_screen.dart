import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';

class RoleSelectScreen extends StatelessWidget {
  final void Function(String role) onRoleChosen;

  const RoleSelectScreen({super.key, required this.onRoleChosen});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Role')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Who is creating an account?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () => onRoleChosen('patient'),
              icon: const Icon(Icons.elderly_rounded, size: 32),
              label: const Text('Patient / Elder'),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => onRoleChosen('caretaker'),
              icon: const Icon(Icons.volunteer_activism_rounded, size: 32),
              label: const Text('Caretaker / Health Worker'),
            ),
          ],
        ),
      ),
    );
  }
}

class SignupScreen extends StatefulWidget {
  final String role;
  final AuthRepository authRepository;
  final void Function(UserModel user) onSuccess;

  const SignupScreen({
    super.key,
    required this.role,
    required this.authRepository,
    required this.onSuccess,
  });

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneOrEmailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '70');
  final _orgCtrl = TextEditingController();
  final _linkCodeCtrl = TextEditingController();
  String _language = 'en';
  String _baseline = 'BEGINNER';
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final contact = _phoneOrEmailCtrl.text.trim();
      final isEmail = contact.contains('@');
      final user = await widget.authRepository.register(
        role: widget.role,
        fullName: _nameCtrl.text.trim(),
        email: isEmail ? contact : null,
        phone: !isEmail ? contact : null,
        password: _passwordCtrl.text,
        pin: _pinCtrl.text.trim().isNotEmpty ? _pinCtrl.text.trim() : null,
        preferredLanguage: _language,
        age: widget.role == 'patient' ? int.tryParse(_ageCtrl.text.trim()) : null,
        baselineProfile: _baseline,
        organization: widget.role == 'caretaker' ? _orgCtrl.text.trim() : null,
        linkCodeInput: widget.role == 'caretaker' ? _linkCodeCtrl.text.trim() : null,
      );
      widget.onSuccess(user);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPatient = widget.role == 'patient';
    return Scaffold(
      appBar: AppBar(title: Text(isPatient ? 'Patient Sign Up' : 'Caretaker Sign Up')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phoneOrEmailCtrl,
              decoration: const InputDecoration(labelText: 'Phone or Email', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password (min 6 chars)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            if (isPatient) ...[
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Optional 4-digit Easy PIN', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _baseline,
                decoration: const InputDecoration(labelText: 'Initial Comfort Profile', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'BEGINNER', child: Text('BEGINNER (Recommended)')),
                  DropdownMenuItem(value: 'INTERMEDIATE', child: Text('INTERMEDIATE')),
                  DropdownMenuItem(value: 'ADVANCED', child: Text('ADVANCED')),
                ],
                onChanged: (v) => setState(() => _baseline = v ?? 'BEGINNER'),
              ),
            ] else ...[
              TextField(
                controller: _orgCtrl,
                decoration: const InputDecoration(labelText: 'Organization / PHC (Optional)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _linkCodeCtrl,
                decoration: const InputDecoration(labelText: 'Patient Link Code (Optional)', border: OutlineInputBorder()),
              ),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(labelText: 'Preferred Language', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'as', child: Text('Assamese (Starter Pack)')),
                DropdownMenuItem(value: 'bn', child: Text('Bengali (Starter Pack)')),
                DropdownMenuItem(value: 'mni', child: Text('Manipuri (Starter Pack)')),
              ],
              onChanged: (v) => setState(() => _language = v ?? 'en'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: Text(_loading ? 'Creating Account...' : 'Create Account'),
            ),
          ],
        ),
      ),
    );
  }
}
