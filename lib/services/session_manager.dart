// lib/services/session_manager.dart
import 'package:flutter/material.dart';
import 'security_service.dart';
import 'api_service.dart';
import 'audit_log_service.dart';

class SessionManager extends ChangeNotifier {
  bool _isAuthenticated = false;
  int _loginAttempts    = 0;
  bool _isLocked        = false;
  DateTime? _sessionStart;
  String? _sessionToken;
  DateTime? _lockUntil;

  bool    get isAuthenticated => _isAuthenticated;
  int     get loginAttempts   => _loginAttempts;
  bool    get isLocked        => _isLocked;
  String? get sessionToken    => _sessionToken;

  bool get isSessionExpired {
    if (_sessionStart == null) return true;
    return DateTime.now().difference(_sessionStart!).inMinutes >=
        SecurityService.sessionTimeoutMinutes;
  }

  int get sessionRemainingSeconds {
    if (_sessionStart == null) return 0;
    final r = (SecurityService.sessionTimeoutMinutes * 60) -
        DateTime.now().difference(_sessionStart!).inSeconds;
    return r < 0 ? 0 : r;
  }

  String get lockRemainingTime {
    if (_lockUntil == null) return '';
    final r = _lockUntil!.difference(DateTime.now());
    if (r.isNegative) {
      _isLocked = false; _loginAttempts = 0; _lockUntil = null;
      return '';
    }
    return '${r.inSeconds} detik';
  }

  Future<void> onLoginSuccess(String userId, String pinHash) async {
    _isAuthenticated = true;
    _loginAttempts   = 0;
    _isLocked        = false;
    _lockUntil       = null;
    _sessionStart    = DateTime.now();
    _sessionToken    = SecurityService.generateSessionToken();

    final res = await ApiService.login(userId, pinHash);
    if (res.success && res.data != null) {
      ApiService.setToken(res.data!['token'] as String);
    }

    // ── AUDIT LOG: login berhasil ──────────────
    await AuditLogService.log(
      type:        AuditEventType.loginSuccess,
      description: 'User $userId login berhasil',
      isSuccess:   true,
    );

    notifyListeners();
  }

  Future<void> onLoginFailure() async {
    _loginAttempts++;
    final isNowLocked = _loginAttempts >= SecurityService.maxLoginAttempts;

    if (isNowLocked) {
      _isLocked  = true;
      _lockUntil = DateTime.now().add(const Duration(seconds: 30));

      // ── AUDIT LOG: akun terkunci ─────────────
      await AuditLogService.log(
        type:        AuditEventType.loginLocked,
        description: 'Akun terkunci setelah ${SecurityService.maxLoginAttempts}x percobaan gagal',
        isSuccess:   false,
      );
    } else {
      // ── AUDIT LOG: login gagal ───────────────
      await AuditLogService.log(
        type:        AuditEventType.loginFailed,
        description: 'Percobaan login gagal ke-$_loginAttempts',
        isSuccess:   false,
      );
    }

    notifyListeners();
  }

  void resetLock() {
    if (_lockUntil != null && DateTime.now().isAfter(_lockUntil!)) {
      _isLocked = false; _loginAttempts = 0; _lockUntil = null;
      notifyListeners();
    }
  }

  void refreshSession() {
    if (_isAuthenticated) _sessionStart = DateTime.now();
  }

  Future<void> logout({bool isTimeout = false}) async {
    // ── AUDIT LOG: logout ────────────────────────
    await AuditLogService.log(
      type:        isTimeout
          ? AuditEventType.logoutTimeout
          : AuditEventType.logoutManual,
      description: isTimeout ? 'Session expired (5 menit)' : 'Logout manual oleh pengguna',
      isSuccess:   true,
    );

    await ApiService.logout();
    ApiService.clearToken();
    _isAuthenticated = false;
    _sessionStart    = null;
    _sessionToken    = null;
    notifyListeners();
  }
}
