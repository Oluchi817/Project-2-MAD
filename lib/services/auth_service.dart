import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(displayName);
    final appUser = AppUser(
      uid: cred.user!.uid,
      displayName: displayName,
      email: email.trim(),
    );
    await _db.collection('users').doc(cred.user!.uid).set(appUser.toMap());
    return cred;
  }

  Future<UserCredential> signInWithEmail(String email, String password) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final cred = await _auth.signInWithProvider(provider);
    if (cred.user != null) {
      await _db.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'displayName': cred.user!.displayName ?? 'Traveler',
        'email': cred.user!.email ?? '',
        'photoUrl': cred.user!.photoURL,
      }, SetOptions(merge: true));
    }
    return cred;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> savePrivatePreferences(
    String uid,
    UserPreferences prefs,
  ) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('preferences')
        .doc('settings')
        .set(prefs.toMap(), SetOptions(merge: true));
  }

  Future<void> signOut() => _auth.signOut();
}