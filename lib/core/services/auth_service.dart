import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'offline_pin_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Initialize Google Sign-In once.
  static final Future<void> _googleInitialization = GoogleSignIn.instance
      .initialize();

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Save profile without replacing existing medical or personal fields.
  // A Firestore error must NOT turn a successful Firebase login into a
  // failed login.
  Future<void> _saveUserProfile(User user, {String? preferredName}) async {
    final userDoc = _firestore.collection('users').doc(user.uid);
    final snapshot = await userDoc.get();

    final existingData = snapshot.data();
    final existingName = existingData?['name'];

    final String savedName =
        existingName is String && existingName.trim().isNotEmpty
        ? existingName.trim()
        : (preferredName?.trim().isNotEmpty == true
              ? preferredName!.trim()
              : (user.displayName?.trim().isNotEmpty == true
                    ? user.displayName!.trim()
                    : (user.email?.split('@').first ?? 'User')));

    final profileData = <String, dynamic>{
      'uid': user.uid,
      'name': savedName,
      'email': user.email ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (!snapshot.exists) {
      profileData['createdAt'] = FieldValue.serverTimestamp();
    }

    await userDoc.set(profileData, SetOptions(merge: true));
  }

  // Best-effort profile sync. Authentication remains successful
  // even if Firestore is temporarily unavailable.
  Future<void> _trySaveUserProfile(User user, {String? preferredName}) async {
    try {
      await _saveUserProfile(user, preferredName: preferredName);
    } catch (e) {
      debugPrint('MedVault profile sync failed: $e');
    }
  }

  Future<void> _trySaveOfflineAccount(User user) async {
    try {
      await OfflinePinService.instance.saveAccount(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'User'),
      );
    } catch (e) {
      debugPrint('MedVault offline account save failed: $e');
    }
  }
  // EMAIL SIGN UP
  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = credential.user;

    if (user != null) {
      try {
        await user.updateDisplayName(cleanName);
      } catch (e) {
        debugPrint('Could not update Firebase display name: $e');
      }

      await _trySaveUserProfile(user, preferredName: cleanName);
      await _trySaveOfflineAccount(user);
    }

    return credential;
  }

  // EMAIL LOGIN
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final user = credential.user;

    if (user != null) {
      await _trySaveUserProfile(user);
      await _trySaveOfflineAccount(user);
    }

    return credential;
  }

  // GOOGLE SIGN IN
  Future<UserCredential> signInWithGoogle() async {
    await _googleInitialization;

    final googleUser = await GoogleSignIn.instance.authenticate();

    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'Google did not provide an authentication token.',
      );
    }

    final oauthCredential = GoogleAuthProvider.credential(idToken: idToken);

    final userCredential = await _auth.signInWithCredential(oauthCredential);

    final user = userCredential.user;

    if (user != null) {
      await _trySaveUserProfile(user, preferredName: user.displayName);
      await _trySaveOfflineAccount(user);
    }

    return userCredential;
  }

  // FORGOT PASSWORD
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }
}

