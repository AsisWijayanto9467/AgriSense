import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../domain/app_user.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    await user.updateDisplayName(name.trim());

    final appUser = AppUser(
      uid: user.uid,
      email: user.email,
      displayName: name.trim(),
      photoUrl: user.photoURL,
    );

    await _firestore.collection('users').doc(user.uid).set({
      'profile': appUser.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await user.reload();
    return appUser;
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return AppUser.fromFirebaseUser(credential.user!);
  }

  Future<void> logout() => _auth.signOut();

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ⭐ Update nama — pakai set(merge: true) agar aman
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User tidak ditemukan');

    await user.updateDisplayName(name.trim());
    await user.reload();

    await _firestore.collection('users').doc(user.uid).set({
      'profile.displayName': name.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ⭐ Update foto — Base64 di Firestore (tanpa Storage)
  Future<void> updatePhoto(Uint8List bytes) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User tidak ditemukan');

    // Cek ukuran (Firestore max 1MB per dokumen, sisakan ruang)
    if (bytes.length > 700 * 1024) {
      throw Exception('Foto terlalu besar (max ~700KB setelah kompres)');
    }

    final base64String = base64Encode(bytes);

    await _firestore.collection('users').doc(user.uid).set({
      'profile.photoBase64': base64String,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}