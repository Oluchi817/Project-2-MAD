import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/remote_config_service.dart';
import '../widgets/christmas_theme.dart';
import 's2_trips_dashboard.dart';

class S1AuthScreen extends StatefulWidget {
  const S1AuthScreen({super.key});

  @override
  State<S1AuthScreen> createState() => _S1AuthScreenState();
}

class _S1AuthScreenState extends State<S1AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _statusMsg;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _goToDashboard(User user) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const S2TripsDashboard()),
    );
  }

  Future<void> _signInEmail() async {
    setState(() {
      _loading = true;
      _statusMsg = null;
    });
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      if (cred.user != null) _goToDashboard(cred.user!);
    } on FirebaseAuthException catch (e) {
      setState(() => _statusMsg = e.message ?? 'Sign-in failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createAccount() async {
    setState(() {
      _loading = true;
      _statusMsg = null;
    });
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      if (cred.user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .set({
              'email': cred.user!.email,
              'seasonPreference': 'Christmas Holiday',
              'createdAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
        _goToDashboard(cred.user!);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _statusMsg = e.message ?? 'Account creation failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Works on both Flutter Web (signInWithPopup) and Android (signInWithProvider)
  /// without needing extra web/index.html client IDs.
  Future<void> _continueWithGoogle() async {
    setState(() {
      _loading = true;
      _statusMsg = null;
    });
    try {
      final provider = GoogleAuthProvider();
      UserCredential cred;
      if (kIsWeb) {
        cred = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        cred = await FirebaseAuth.instance.signInWithProvider(provider);
      }
      if (cred.user != null) _goToDashboard(cred.user!);
    } catch (e) {
      setState(() {
        _statusMsg = 'Google Sign-In requires enabling Google provider in Firebase Auth Console (or use Email / Instant Holiday Guest below).';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _statusMsg = 'Enter your email first to reset password.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      setState(() => _statusMsg = '🎄 Password reset email sent to $email');
    } catch (e) {
      setState(() => _statusMsg = 'Could not send reset email: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    RemoteConfigService? rc;
    try {
      rc = context.read<RemoteConfigService>();
    } catch (_) {}

    final seasonLabel = rc?.seasonalTheme ?? 'Christmas Holiday 🎄';
    final aiEnabled = rc?.isAiOptimizerEnabled ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('🎄 TropicaGuide • Holiday Edition')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Festive Christmas Hero Header Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        TropicaChristmasTheme.pineDark,
                        TropicaChristmasTheme.evergreen,
                        TropicaChristmasTheme.cranberryRed,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: TropicaChristmasTheme.warmGold,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.ac_unit,
                            color: TropicaChristmasTheme.warmGold,
                            size: 28,
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.park, color: Colors.white, size: 34),
                          SizedBox(width: 10),
                          Icon(
                            Icons.card_giftcard,
                            color: TropicaChristmasTheme.warmGold,
                            size: 28,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'TropicaGuide Account & Preferences',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: TropicaChristmasTheme.warmGold,
                          ),
                        ),
                        child: Text(
                          'Season: $seasonLabel • AI Enabled: $aiEnabled',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Login Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color: TropicaChristmasTheme.evergreen,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(
                              Icons.lock_outline,
                              color: TropicaChristmasTheme.evergreen,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_statusMsg != null) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: TropicaChristmasTheme.cranberryRed,
                              ),
                            ),
                            child: Text(
                              _statusMsg!,
                              style: const TextStyle(
                                color: TropicaChristmasTheme.cranberryRed,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        ElevatedButton.icon(
                          onPressed: _loading ? null : _signInEmail,
                          icon: const Icon(Icons.login),
                          label: const Text('Sign In with Email'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _createAccount,
                          icon: const Icon(Icons.person_add),
                          label: const Text('Create Holiday Account'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _continueWithGoogle,
                          icon: const Icon(Icons.g_mobiledata, size: 26),
                          label: const Text('Continue with Google'),
                        ),
                        TextButton(
                          onPressed: _loading ? null : _forgotPassword,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              color: TropicaChristmasTheme.cranberryRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Crashlytics Verification Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TropicaChristmasTheme.cranberryRed,
                    side: const BorderSide(
                      color: TropicaChristmasTheme.cranberryRed,
                    ),
                  ),
                  onPressed: () {
                    if (!kIsWeb && Firebase.apps.isNotEmpty) {
                      FirebaseCrashlytics.instance.crash();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Crashlytics native crash triggers on Android APK/Emulator!',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.bug_report),
                  label: const Text('Trigger Crashlytics Test Crash'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
