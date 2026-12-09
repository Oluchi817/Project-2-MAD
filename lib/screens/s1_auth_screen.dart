import 'package:flutter/material.dart';
import '../models/trip_models.dart';
import '../services/auth_service.dart';

class S1AuthScreen extends StatefulWidget {
  const S1AuthScreen({super.key});

  @override
  State<S1AuthScreen> createState() => _S1AuthScreenState();
}

class _S1AuthScreenState extends State<S1AuthScreen> {
  final _authService = AuthService();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isRegister = false;
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isRegister) {
        await _authService.registerWithEmail(
          _nameCtrl.text,
          _emailCtrl.text,
          _passCtrl.text,
        );
      } else {
        await _authService.signInWithEmail(_emailCtrl.text, _passCtrl.text);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter your email above to send a reset link.');
      return;
    }
    try {
      await _authService.sendPasswordReset(_emailCtrl.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent.')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.flight_takeoff, size: 56, color: Colors.teal),
                const SizedBox(height: 12),
                Text(
                  'TropicaGuide',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 24),
                if (_isRegister) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isRegister ? 'Create Account' : 'Sign In'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () async {
                          setState(() => _loading = true);
                          try {
                            await _authService.signInWithGoogle();
                          } catch (e) {
                            setState(() => _error = e.toString());
                          } finally {
                            if (mounted) setState(() => _loading = false);
                          }
                        },
                  icon: const Icon(Icons.login),
                  label: const Text('Continue with Google'),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () =>
                          setState(() => _isRegister = !_isRegister),
                      child: Text(
                        _isRegister
                            ? 'Already have an account? Sign In'
                            : 'Need an account? Register',
                      ),
                    ),
                    TextButton(
                      onPressed: _resetPassword,
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PrivatePreferencesSheet extends StatefulWidget {
  final String uid;
  const PrivatePreferencesSheet({super.key, required this.uid});

  @override
  State<PrivatePreferencesSheet> createState() =>
      _PrivatePreferencesSheetState();
}

class _PrivatePreferencesSheetState extends State<PrivatePreferencesSheet> {
  final _authService = AuthService();
  double _budget = 1500;
  String _season = 'Summer';
  String _pace = 'Balanced';
  String _accessibility = 'Standard';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await _authService.getPrivatePreferences(widget.uid);
    if (mounted) {
      setState(() {
        _budget = prefs.budget;
        _season = prefs.season;
        _pace = prefs.pace;
        _accessibility = prefs.accessibility;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Private Travel Preferences',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Stored privately under users/{uid}/preferences/private',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Text('Target Budget: \$${_budget.round()}'),
          Slider(
            value: _budget,
            min: 200,
            max: 10000,
            divisions: 49,
            onChanged: (v) => setState(() => _budget = v),
          ),
          DropdownButtonFormField<String>(
            initialValue: _season,
            decoration: const InputDecoration(labelText: 'Preferred Season'),
            items: ['Spring', 'Summer', 'Fall', 'Winter']
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => _season = v!),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _pace,
            decoration: const InputDecoration(labelText: 'Trip Pace'),
            items: ['Relaxed', 'Balanced', 'Packed']
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => _pace = v!),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _accessibility,
            decoration: const InputDecoration(labelText: 'Accessibility'),
            items: ['Standard', 'Wheelchair Friendly', 'Low Walking']
                .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                .toList(),
            onChanged: (v) => setState(() => _accessibility = v!),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await _authService.savePrivatePreferences(
                widget.uid,
                UserPreferences(
                  budget: _budget,
                  season: _season,
                  pace: _pace,
                  accessibility: _accessibility,
                ),
              );
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Save Private Preferences'),
          ),
        ],
      ),
    );
  }
}