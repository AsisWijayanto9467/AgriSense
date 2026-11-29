import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/notification_helper.dart';
import '../../data/auth_repository.dart';
import '../../domain/app_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _listenAuthState();
  }

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  void _listenAuthState() {
    _repository.authStateChanges.listen((User? fbUser) async {
      if (fbUser == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        notifyListeners();
        return;
      }

      _status = AuthStatus.authenticated;
      _user = AppUser.fromFirebaseUser(fbUser);
      notifyListeners(); // tampilkan dulu, lalu lengkapi profil

      await _loadProfile(fbUser.uid);
    });
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final profile = await _repository.fetchProfile(uid);
      // pastikan user belum berganti/logout selama menunggu
      if (_user == null || _user!.uid != uid) return;

      final b64 = profile.photoBase64;
      final name = profile.displayName;
      _user = _user!.copyWith(
        photoBase64: (b64 != null && b64.isNotEmpty) ? b64 : null,
        displayName: (name != null && name.isNotEmpty) ? name : null,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ Gagal load profile dari Firestore: $e');
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.register(
          name: name, email: email, password: password);
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      // ⭐ Jangan menimpa _user di sini; listener authStateChanges
      // yang mengisi user + foto dari Firestore (menghindari race).
      await _repository.login(email: email, password: password);
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapError(e);
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await NotificationHelper.cancelAll(); // ⭐ BARU
    await _repository.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    try {
      await _repository.sendPasswordReset(email);
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateDisplayName(String name) async {
    _setLoading(true);
    try {
      await _repository.updateDisplayName(name);
      _user = _user?.copyWith(displayName: name.trim());
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ updateDisplayName: $e');
      _errorMessage = 'Gagal update nama: $e';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePhoto(Uint8List bytes) async {
    _setLoading(true);
    try {
      await _repository.updatePhoto(bytes);
      _user = _user?.copyWith(photoBase64: base64Encode(bytes));
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ updatePhoto: $e');
      _errorMessage = 'Gagal upload foto: $e';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'user-not-found':
        return 'Akun tidak ditemukan.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah.';
      default:
        return 'Gagal: ${e.message ?? e.code}';
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}