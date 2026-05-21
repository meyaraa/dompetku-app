// lib/services/session_manager.dart

// SESSION MANAGER
// Mengelola: login attempts, session timeout, status autentikasi


import 'package:flutter/material.dart';
import 'security_service.dart';

class SessionManager extends ChangeNotifier {

  // STATE SESSION

  bool _isAuthenticated = false;
  int _loginAttempts = 0;
  bool _isLocked = false;
  DateTime? _sessionStart;
  String? _sessionToken;
  DateTime? _lockUntil;

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  int get loginAttempts => _loginAttempts;
  bool get isLocked => _isLocked;
  String? get sessionToken => _sessionToken;

  // CEK SESSION TIMEOUT
  // Otomatis logout setelah 5 menit tidak aktif
 
  bool get isSessionExpired {
    if (_sessionStart == null) return true;
    final elapsed = DateTime.now().difference(_sessionStart!);
    return elapsed.inMinutes >= SecurityService.sessionTimeoutMinutes;
  }

  // Sisa waktu session dalam detik
  int get sessionRemainingSeconds {
    if (_sessionStart == null) return 0;
    final elapsed = DateTime.now().difference(_sessionStart!);
    final remaining =
        (SecurityService.sessionTimeoutMinutes * 60) - elapsed.inSeconds;
    return remaining < 0 ? 0 : remaining;
  }

  // Sisa waktu lockout
  String get lockRemainingTime {
    if (_lockUntil == null) return '';
    final remaining = _lockUntil!.difference(DateTime.now());
    if (remaining.isNegative) {
      _isLocked = false;
      _loginAttempts = 0;
      _lockUntil = null;
      return '';
    }
    return '${remaining.inSeconds} detik';
  }

  // LOGIN BERHASIL

  void onLoginSuccess() {
    _isAuthenticated = true;
    _loginAttempts = 0;
    _isLocked = false;
    _lockUntil = null;
    _sessionStart = DateTime.now();
    _sessionToken = SecurityService.generateSessionToken();
    notifyListeners();
  }

  // LOGIN GAGAL
  // Tambah counter, kunci akun jika >= 3 percobaan

  void onLoginFailure() {
    _loginAttempts++;
    if (_loginAttempts >= SecurityService.maxLoginAttempts) {
      _isLocked = true;
      // Lockout 30 detik (demo), produksi: bisa 15-30 menit
      _lockUntil = DateTime.now().add(const Duration(seconds: 30));
    }
    notifyListeners();
  }

  // RESET LOCK setelah timeout selesai

  void resetLock() {
    if (_lockUntil != null && DateTime.now().isAfter(_lockUntil!)) {
      _isLocked = false;
      _loginAttempts = 0;
      _lockUntil = null;
      notifyListeners();
    }
  }

  // REFRESH SESSION (reset timer saat ada aktivitas)

  void refreshSession() {
    if (_isAuthenticated) {
      _sessionStart = DateTime.now();
    }
  }


  // LOGOUT

  void logout() {
    _isAuthenticated = false;
    _sessionStart = null;
    _sessionToken = null;
    notifyListeners();
  }
}
