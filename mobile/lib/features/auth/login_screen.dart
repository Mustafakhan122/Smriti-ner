import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  final AuthRepository authRepository;
  final void Function(UserModel user) onSuccess;

  const LoginScreen({
    super.key,
    required this.authRepository,
    required this.onSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierCtrl = TextEditingController();
  final _secretCtrl = TextEditingController();
  bool _usePin = false;
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await widget.authRepository.login(
        identifier: _identifierCtrl.text.trim(),
        password: _usePin ? null : _secretCtrl.text,
        pin: _usePin ? _secretCtrl.text.trim() : null,
      );
      widget.onSuccess(user);
    } catch (e) {
      setState(() {
        _error = 'Could not sign in. Please check your phone/email and ${_usePin ? "PIN" : "password"}.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                title: const Text('Use 4-digit Elderly PIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                value: _usePin,
                onChanged: (v) => setState(() => _usePin = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _identifierCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone Number or Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _secretCtrl,
                obscureText: true,
                keyboardType: _usePin ? TextInputType.number : TextInputType.text,
                decoration: InputDecoration(
                  labelText: _usePin ? '4-6 Digit PIN' : 'Password',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: Text(_loading ? 'Signing in...' : 'Sign In'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
