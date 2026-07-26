import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ─────────────────────────────────────────────────────────────
// MODEL: Log Entry
// ─────────────────────────────────────────────────────────────
enum AuditEventType {
  loginSuccess,
  loginFailed,
  loginLocked,
  logoutManual,
  logoutTimeout,
  logoutAllSessions,
  transferSuccess,
  transferFailed,
  topUpSuccess,
  pinChanged,
  dataDeleted,
  tokenValidated,
  registrationSuccess,
  securitySettingsOpened,
}

class AuditLogEntry {
  final String id;
  final AuditEventType type;
  final DateTime timestamp;
  final String description; // non-sensitif
  final bool isSuccess;

  AuditLogEntry({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.description,
    required this.isSuccess,
  });

  // Serialisasi ke string untuk disimpan di storage
  String serialize() =>
      '${id}|${type.index}|${timestamp.toIso8601String()}|$description|$isSuccess';

  static AuditLogEntry? deserialize(String raw) {
    try {
      final parts = raw.split('|');
      if (parts.length < 5) return null;
      return AuditLogEntry(
        id:          parts[0],
        type:        AuditEventType.values[int.parse(parts[1])],
        timestamp:   DateTime.parse(parts[2]),
        description: parts[3],
        isSuccess:   parts[4] == 'true',
      );
    } catch (_) {
      return null;
    }
  }

  String get typeLabel {
    switch (type) {
      case AuditEventType.loginSuccess:         return 'Login Berhasil';
      case AuditEventType.loginFailed:          return 'Login Gagal';
      case AuditEventType.loginLocked:          return 'Akun Terkunci';
      case AuditEventType.logoutManual:         return 'Logout Manual';
      case AuditEventType.logoutTimeout:        return 'Logout (Timeout)';
      case AuditEventType.logoutAllSessions:    return 'Logout Semua Sesi';
      case AuditEventType.transferSuccess:      return 'Transfer Berhasil';
      case AuditEventType.transferFailed:       return 'Transfer Gagal';
      case AuditEventType.topUpSuccess:         return 'Top Up Berhasil';
      case AuditEventType.pinChanged:           return 'PIN Diubah';
      case AuditEventType.dataDeleted:          return 'Data Dihapus';
      case AuditEventType.tokenValidated:       return 'Token Divalidasi';
      case AuditEventType.registrationSuccess:  return 'Registrasi Berhasil';
      case AuditEventType.securitySettingsOpened: return 'Buka Pengaturan';
    }
  }
}

// ─────────────────────────────────────────────────────────────
// AUDIT LOG SERVICE
// ─────────────────────────────────────────────────────────────
class AuditLogService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyCount   = 'audit_count';
  static const _keyPrefix  = 'audit_log_';
  static const int maxLogs = 50; // Batasi 50 entry agar tidak membengkak

  // Cache in-memory agar tidak selalu baca storage
  static final List<AuditLogEntry> _cache = [];
  static bool _loaded = false;

  // ─────────────────────────────────────────────
  // TAMBAH LOG BARU
  // ─────────────────────────────────────────────
  static Future<void> log({
    required AuditEventType type,
    required String description,
    bool isSuccess = true,
  }) async {
    // KEAMANAN: pastikan deskripsi tidak mengandung data sensitif
    final safeDesc = _sanitizeDescription(description);

    final entry = AuditLogEntry(
      id:          '${DateTime.now().millisecondsSinceEpoch}',
      type:        type,
      timestamp:   DateTime.now(),
      description: safeDesc,
      isSuccess:   isSuccess,
    );

    // Tambah ke cache
    _cache.insert(0, entry);
    if (_cache.length > maxLogs) _cache.removeLast();

    // Simpan ke storage (async, non-blocking terhadap UI)
    _persistToStorage(entry);
  }

  // ─────────────────────────────────────────────
  // LOAD SEMUA LOG dari storage
  // ─────────────────────────────────────────────
  static Future<List<AuditLogEntry>> getLogs() async {
    if (_loaded) return List.unmodifiable(_cache);

    try {
      final countStr = await _storage.read(key: _keyCount);
      final count    = int.tryParse(countStr ?? '0') ?? 0;

      _cache.clear();
      for (int i = 0; i < count && i < maxLogs; i++) {
        final raw = await _storage.read(key: '$_keyPrefix$i');
        if (raw != null) {
          final entry = AuditLogEntry.deserialize(raw);
          if (entry != null) _cache.add(entry);
        }
      }
      // Sort terbaru dulu
      _cache.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      _loaded = true;
    } catch (_) {}

    return List.unmodifiable(_cache);
  }

  // ─────────────────────────────────────────────
  // HAPUS SEMUA LOG (dipanggil saat Secure Delete)
  // ─────────────────────────────────────────────
  static Future<void> clearAllLogs() async {
    try {
      final countStr = await _storage.read(key: _keyCount);
      final count    = int.tryParse(countStr ?? '0') ?? 0;
      for (int i = 0; i < count; i++) {
        await _storage.delete(key: '$_keyPrefix$i');
      }
      await _storage.delete(key: _keyCount);
      _cache.clear();
      _loaded = false;
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // HELPER: Simpan ke storage
  // ─────────────────────────────────────────────
  static Future<void> _persistToStorage(AuditLogEntry entry) async {
    try {
      final countStr = await _storage.read(key: _keyCount);
      int count      = int.tryParse(countStr ?? '0') ?? 0;

      if (count >= maxLogs) {
        // Geser semua ke bawah (FIFO)
        for (int i = maxLogs - 1; i > 0; i--) {
          final prev = await _storage.read(key: '$_keyPrefix${i - 1}');
          if (prev != null) {
            await _storage.write(key: '$_keyPrefix$i', value: prev);
          }
        }
        await _storage.write(key: '$_keyPrefix 0', value: entry.serialize());
      } else {
        await _storage.write(key: '$_keyPrefix$count', value: entry.serialize());
        await _storage.write(key: _keyCount, value: '${count + 1}');
      }
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // HELPER: Sanitasi deskripsi — hapus data sensitif
  // ─────────────────────────────────────────────
  static String _sanitizeDescription(String desc) {
    // Hapus pola nomor HP
    var safe = desc.replaceAll(RegExp(r'(08|\+62)\d{8,11}'), '[nomor]');
    // Hapus pola angka besar (nominal transaksi)
    safe = safe.replaceAll(RegExp(r'\b\d{5,}\b'), '[nominal]');
    // Hapus karakter berbahaya
    safe = safe.replaceAll(RegExp(r'''[<>"';\\]'''), '');
    return safe.trim();
  }
}
