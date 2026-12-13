import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/remote_config_service.dart';
import '../services/telemetry_service.dart';

class S1AuthScreen extends StatefulWidget {
  const S1AuthScreen({super.key});

  @override
  State<S1AuthScreen> createState() => _S1AuthScreenState();
}

class _S1AuthScreenState extends State<S1AuthScreen> {
  final _auth = AuthService();
  final _rc = RemoteConfigService();
  final _telemetry = TelemetryService();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController(text: '1500');
  String _season = 'summer';
  String _pace = 'balanced';
  bool _accessible = false;
  String _themeBanner = 'Loading theme...';
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadRemoteConfig();
  }

  Future<void> _loadRemoteConfig() async {
    await _rc.initAndFetch();
    if (!mounted) return;
    setState(() {
      _themeBanner =
          'Season: ${_rc.seasonalTheme} • AI Enabled: ${_rc.isAiOptimizerEnabled}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('TropicaGuide Account & Preferences')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Chip(label: Text(_themeBanner)),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_status!, style: const TextStyle(color: Colors.teal)),
            ),
          if (user == null) ...[
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                await _auth.signInWithEmail(_emailCtrl.text, _passCtrl.text);
                setState(() => _status = 'Signed in!');
              },
              child: const Text('Sign In with Email'),
            ),
            OutlinedButton(
              onPressed: () async {
                await _auth.signUpWithEmail(
                  email: _emailCtrl.text,
                  password: _passCtrl.text,
                  displayName: _emailCtrl.text.split('@').first,
                );
                setState(() => _status = 'Account created!');
              },
              child: const Text('Create Account'),
            ),
            OutlinedButton(
              onPressed: () async {
                await _auth.signInWithGoogle();
                setState(() => _status = 'Signed in with Google!');
              },
              child: const Text('Continue with Google'),
            ),
            TextButton(
              onPressed: () async {
                await _auth.sendPasswordReset(_emailCtrl.text);
                setState(() => _status = 'Password reset email sent.');
              },
              child: const Text('Forgot Password?'),
            ),
          ] else ...[
            Text('Signed in as ${user.email}'),
            const Divider(height: 24),
            const Text('Private Travel Preferences (Only You Can Read)'),
            TextField(
              controller: _budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max Budget (USD)'),
            ),
            DropdownButton<String>(
              value: _season,
              items: const [
                DropdownMenuItem(value: 'summer', child: Text('Summer')),
                DropdownMenuItem(value: 'winter', child: Text('Winter')),
                DropdownMenuItem(value: 'spring', child: Text('Spring')),
              ],
              onChanged: (v) => setState(() => _season = v ?? 'summer'),
            ),
            DropdownButton<String>(
              value: _pace,
              items: const [
                DropdownMenuItem(value: 'relaxed', child: Text('Relaxed')),
                DropdownMenuItem(value: 'balanced', child: Text('Balanced')),
                DropdownMenuItem(value: 'packed', child: Text('Packed')),
              ],
              onChanged: (v) => setState(() => _pace = v ?? 'balanced'),
            ),
            SwitchListTile(
              title: const Text('Wheelchair Accessible'),
              value: _accessible,
              onChanged: (v) => setState(() => _accessible = v),
            ),
            ElevatedButton(
              onPressed: () async {
                await _auth.savePrivatePreferences(
                  user.uid,
                  UserPreferences(
                    maxBudget: double.tryParse(_budgetCtrl.text) ?? 1500,
                    preferredSeason: _season,
                    pace: _pace,
                    wheelchairAccessible: _accessible,
                  ),
                );
                setState(() => _status = 'Private preferences saved.');
              },
              child: const Text('Save Private Preferences'),
            ),
            TextButton(
              onPressed: () async {
                await _auth.signOut();
                setState(() => _status = 'Signed out.');
              },
              child: const Text('Sign Out'),
            ),
          ],
          const Divider(height: 32),
          OutlinedButton.icon(
            icon: const Icon(Icons.bug_report, color: Colors.red),
            label: const Text('Trigger Crashlytics Test Crash'),
            onPressed: _telemetry.forceTestCrash,
          ),
        ],
      ),
    );
  }
}
