// lib/services/storage_service.dart
// ============================================================
// STORAGE SERVICE — DompetKu
//
// Mengelola penyimpanan PERSISTEN menggunakan flutter_secure_storage
// yang di Android menggunakan Android Keystore System.
//
// Data yang disimpan:
//   • Status registrasi     → plaintext ("true")
//   • User ID               → plaintext (tidak sensitif)
//   • Nama pengguna         → plaintext (tidak sensitif)
//   • Nomor HP              → AES-256-GCM encrypted
//   • PIN hash              → SHA-256 hash (tidak bisa di-reverse)
//   • Saldo                 → AES-256-GCM encrypted
//   • Registered timestamp  → plaintext
//
// Kunci AES dikelola oleh CryptoKeyService (Android Keystore).
// Tidak ada data sensitif yang tersimpan plaintext.
// ============================================================

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/transaction_model.dart';
import 'crypto_key_service.dart';
import 'audit_log_service.dart';
import 'security_service.dart';

class StorageService {
  // ─────────────────────────────────────────────────────────
  // INSTANCE flutter_secure_storage
  // Android: EncryptedSharedPreferences backed by Android Keystore
  // ─────────────────────────────────────────────────────────
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
    ),
  );

  // ─────────────────────────────────────────────────────────
  // KEY CONSTANTS — semua key storage terpusat di sini
  // ─────────────────────────────────────────────────────────
  static const _kIsRegistered   = 'dk_is_registered';
  static const _kUserId         = 'dk_user_id';
  static const _kUserName       = 'dk_user_name';
  static const _kUserPhone      = 'dk_user_phone';      // encrypted
  static const _kUserPinHash    = 'dk_user_pin_hash';   // SHA-256 hash
  static const _kUserBalance    = 'dk_user_balance';    // encrypted
  static const _kRegisteredAt   = 'dk_registered_at';

  // ─────────────────────────────────────────────────────────
  // CEK APAKAH PENGGUNA SUDAH REGISTRASI
  // ─────────────────────────────────────────────────────────
  static Future<bool> isRegistered() async {
    final val = await _storage.read(key: _kIsRegistered);
    return val == 'true';
  }

  // ─────────────────────────────────────────────────────────
  // SIMPAN DATA REGISTRASI
  // Dipanggil satu kali saat pengguna pertama kali mendaftar
  // ─────────────────────────────────────────────────────────
  static Future<void> saveRegistration({
    required String name,
    required String phone,
    required String pin,
    double initialBalance = 0.0,
  }) async {
    // Generate user ID unik
    final userId = 'USR-${DateTime.now().millisecondsSinceEpoch}';

    // Hash PIN — tidak pernah simpan PIN asli
    final pinHash = SecurityService.hashPin(pin);

    // Enkripsi data sensitif dengan AES-256-GCM
    final encryptedPhone   = await CryptoKeyService.encrypt(phone);
    final encryptedBalance = await CryptoKeyService.encrypt(
      initialBalance.toString(),
    );

    // Simpan semua ke flutter_secure_storage (Android Keystore)
    await Future.wait([
      _storage.write(key: _kIsRegistered,  value: 'true'),
      _storage.write(key: _kUserId,        value: userId),
      _storage.write(key: _kUserName,      value: name),          // nama tidak sensitif
      _storage.write(key: _kUserPhone,     value: encryptedPhone),
      _storage.write(key: _kUserPinHash,   value: pinHash),
      _storage.write(key: _kUserBalance,   value: encryptedBalance),
      _storage.write(key: _kRegisteredAt,  value: DateTime.now().toIso8601String()),
    ]);
  }

  // ─────────────────────────────────────────────────────────
  // LOAD DATA PENGGUNA
  // Dipanggil saat login untuk memuat data dari storage
  // ─────────────────────────────────────────────────────────
  static Future<UserModel?> loadUser() async {
    final registered = await isRegistered();
    if (!registered) return null;

    // Baca semua data sekaligus
    final results = await Future.wait([
      _storage.read(key: _kUserId),
      _storage.read(key: _kUserName),
      _storage.read(key: _kUserPhone),
      _storage.read(key: _kUserPinHash),
      _storage.read(key: _kUserBalance),
    ]);

    final userId      = results[0];
    final name        = results[1];
    final encPhone    = results[2];
    final pinHash     = results[3];
    final encBalance  = results[4];

    if (userId == null || name == null || encPhone == null ||
        pinHash == null || encBalance == null) {
      return null;
    }

    // Dekripsi data sensitif
    final phone   = await CryptoKeyService.decrypt(encPhone);
    final balance = double.tryParse(
      await CryptoKeyService.decrypt(encBalance),
    ) ?? 0.0;

    return UserModel(
      id:      userId,
      name:    name,
      phone:   phone,
      pinHash: pinHash,
      balance: balance,
    );
  }

  // ─────────────────────────────────────────────────────────
  // UPDATE SALDO
  // Dipanggil setelah setiap transaksi
  // ─────────────────────────────────────────────────────────
  static Future<void> updateBalance(double newBalance) async {
    final encrypted = await CryptoKeyService.encrypt(newBalance.toString());
    await _storage.write(key: _kUserBalance, value: encrypted);
  }

  // ─────────────────────────────────────────────────────────
  // UPDATE PIN
  // Dipanggil dari halaman Pengaturan Keamanan
  // ─────────────────────────────────────────────────────────
  static Future<void> updatePin(String newPin) async {
    final newHash = SecurityService.hashPin(newPin);
    await _storage.write(key: _kUserPinHash, value: newHash);
    // AUDIT LOG: PIN berhasil diubah
    await AuditLogService.log(
      type:        AuditEventType.pinChanged,
      description: 'PIN akun berhasil diubah',
      isSuccess:   true,
    );
  }

  // ─────────────────────────────────────────────────────────
  // HAPUS SEMUA DATA (Secure Delete)
  // Dipanggil dari "Hapus Akun" di Pengaturan
  // Setelah ini, kunci AES juga dihapus → semua data tak bisa didekripsi
  // ─────────────────────────────────────────────────────────
  static Future<void> deleteAllData() async {
    // AUDIT LOG: catat sebelum dihapus
    await AuditLogService.log(
      type:        AuditEventType.dataDeleted,
      description: 'Semua data akun dihapus permanen oleh pengguna',
      isSuccess:   true,
    );
    await AuditLogService.clearAllLogs(); // hapus log juga
    await _storage.deleteAll();
    await CryptoKeyService.deleteKey();
  }

  // ─────────────────────────────────────────────────────────
  // AMBIL PIN HASH (untuk verifikasi)
  // ─────────────────────────────────────────────────────────
  static Future<String?> getPinHash() async {
    return _storage.read(key: _kUserPinHash);
  }

  // ─────────────────────────────────────────────────────────
  // AMBIL WAKTU REGISTRASI (untuk info privasi)
  // ─────────────────────────────────────────────────────────
  static Future<String?> getRegisteredAt() async {
    return _storage.read(key: _kRegisteredAt);
  }
}