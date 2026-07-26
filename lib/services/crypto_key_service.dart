// lib/services/crypto_key_service.dart
// ============================================================
// CRYPTO KEY SERVICE — DompetKu
//
// Mengelola siklus hidup kunci AES-256:
//   • Generate kunci acak saat instalasi pertama
//   • Simpan kunci di Android Keystore via flutter_secure_storage
//   • Ambil kunci saat diperlukan untuk enkripsi/dekripsi
//   • TIDAK PERNAH menyimpan kunci di kode (no hardcoded key)
//
// Ini memperbaiki kelemahan utama versi sebelumnya yang
// menggunakan 'EWALLET_KEY' hardcoded di source code.
// ============================================================

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'security_service.dart';

class CryptoKeyService {
  // flutter_secure_storage → menggunakan Android Keystore System
  // Data dienkripsi oleh OS Android di hardware-level (TEE/Secure Enclave)
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true, // Gunakan EncryptedSharedPreferences
    ),
  );

  // Singleton key cache (hanya valid selama app berjalan)
  static String? _cachedKey;

  // ─────────────────────────────────────────────────────────
  // INISIALISASI KUNCI
  // Dipanggil sekali saat app pertama kali dibuka.
  // Jika kunci sudah ada di Keystore → pakai yang lama.
  // Jika belum ada → generate baru dan simpan.
  // ─────────────────────────────────────────────────────────
  static Future<void> initialize() async {
    final existingKey = await _storage.read(
      key: SecurityService.aesKeyStorageKey,
    );

    if (existingKey == null) {
      // Instalasi pertama: generate kunci AES-256 acak
      final newKey = SecurityService.generateAesKey();
      await _storage.write(
        key: SecurityService.aesKeyStorageKey,
        value: newKey,
      );
      _cachedKey = newKey;
    } else {
      _cachedKey = existingKey;
    }
  }

  // ─────────────────────────────────────────────────────────
  // AMBIL KUNCI AES
  // Gunakan cache jika tersedia untuk mengurangi I/O ke Keystore
  // ─────────────────────────────────────────────────────────
  static Future<String> getKey() async {
    if (_cachedKey != null) return _cachedKey!;
    final key = await _storage.read(key: SecurityService.aesKeyStorageKey);
    if (key == null) {
      // Fallback: reinitialize jika kunci hilang
      await initialize();
      return _cachedKey!;
    }
    _cachedKey = key;
    return key;
  }

  // ─────────────────────────────────────────────────────────
  // ENKRIPSI (async — perlu ambil kunci dari Keystore dulu)
  // ─────────────────────────────────────────────────────────
  static Future<String> encrypt(String plaintext) async {
    final key = await getKey();
    return SecurityService.encryptAES(plaintext, key);
  }

  // ─────────────────────────────────────────────────────────
  // DEKRIPSI
  // ─────────────────────────────────────────────────────────
  static Future<String> decrypt(String ciphertext) async {
    final key = await getKey();
    return SecurityService.decryptAES(ciphertext, key);
  }

  // ─────────────────────────────────────────────────────────
  // HAPUS KUNCI (untuk fitur "Hapus Semua Data")
  // Setelah kunci dihapus, semua data terenkripsi tidak bisa
  // lagi didekripsi → efek "secure wipe"
  // ─────────────────────────────────────────────────────────
  static Future<void> deleteKey() async {
    await _storage.delete(key: SecurityService.aesKeyStorageKey);
    _cachedKey = null;
  }

  // Bersihkan cache (dipanggil saat logout)
  static void clearCache() {
    _cachedKey = null;
  }
}
