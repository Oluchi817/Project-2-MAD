import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/trip_models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserProfile(cred.user!);
    return cred;
  }

  Future<UserCredential> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user!.updateDisplayName(name.trim());
    await _ensureUserProfile(cred.user!, overrideName: name.trim());
    return cred;
  }

  Future<UserCredential?> signInWithGoogle() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return null;
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final cred = await _auth.signInWithCredential(credential);
    await _ensureUserProfile(cred.user!);
    return cred;
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  Future<void> _ensureUserProfile(User user, {String? overrideName}) async {
    final docRef = _db.collection('users').doc(user.uid);
    final snap = await docRef.get();
    if (!snap.exists) {
      final profile = AppUser(
        uid: user.uid,
        name: overrideName ?? user.displayName ?? 'Traveler',
        email: user.email ?? '',
        photoUrl: user.photoURL,
      );
      await docRef.set(profile.toMap());
    }
  }

  Future<UserPreferences> getPrivatePreferences(String uid) async {
    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('preferences')
        .doc('private')
        .get();
    return UserPreferences.fromMap(doc.data());
  }

  Future<void> savePrivatePreferences(String uid, UserPreferences prefs) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('preferences')
        .doc('private')
        .set(prefs.toMap(), SetOptions(merge: true));
  }
}