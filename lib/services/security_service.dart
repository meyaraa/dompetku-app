// lib/services/security_service.dart
// ============================================================
// SECURITY SERVICE — DompetKu
//
// Mengelola:
//   1. SHA-256 + Salt   → hashing PIN (one-way)
//   2. AES-256-GCM      → enkripsi data transaksi (NIST-approved)
//   3. Caesar Cipher    → demo pembanding kriptografi KLASIK (tidak aman)
//   4. Session token    → random token berbasis Random.secure()
//   5. Validasi input   → regex + sanitasi
// ============================================================

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

class SecurityService {
  // ─────────────────────────────────────────────────────────
  // KONSTANTA KEAMANAN
  // ─────────────────────────────────────────────────────────
  static const int maxLoginAttempts     = 3;  // Batas percobaan login
  static const int sessionTimeoutMinutes = 5; // Session timeout (menit)

  // Salt untuk hashing PIN (bukan kunci enkripsi — hanya untuk hash)
  // Salt ini BOLEH ada di kode karena fungsinya hanya memperkuat hash,
  // bukan untuk melindungi data terenkripsi.
  static const String _pinSalt = 'DOMPETKU_SALT_APP_2X0X2X6_AMAN';

  // Nama key yang dipakai saat menyimpan AES key ke flutter_secure_storage
  // Key enkripsi sesungguhnya TIDAK hardcoded — dibuat saat instalasi pertama
  // dan disimpan di Android Keystore via flutter_secure_storage
  static const String aesKeyStorageKey = 'dompetku_aes_key_v1';

  // ─────────────────────────────────────────────────────────
  // 1. SHA-256 HASHING PIN + SALT
  //    Kriptografi Modern: One-way hash function
  //    Input: PIN asli → Output: 64-char hex string
  //    Tidak bisa di-reverse → PIN asli tidak pernah tersimpan
  // ─────────────────────────────────────────────────────────
  static String hashPin(String pin) {
    final saltedPin = '$_pinSalt:$pin:$_pinSalt';
    final bytes     = utf8.encode(saltedPin);
    final digest    = sha256.convert(bytes);
    return digest.toString();
  }

  // Verifikasi PIN: hash input lalu bandingkan
  static bool verifyPin(String inputPin, String storedHash) {
    return hashPin(inputPin) == storedHash;
  }

  // ─────────────────────────────────────────────────────────
  // 2. AES-256-GCM ENKRIPSI DATA TRANSAKSI
  //    NIST-approved symmetric encryption (menggantikan XOR)
  //
  //    Keunggulan vs XOR sebelumnya:
  //    • Kunci 256-bit acak (bukan hardcoded 'EWALLET_KEY')
  //    • IV (Initialization Vector) acak setiap enkripsi
  //    • GCM mode: authenticated encryption (deteksi tampering)
  //    • Tidak deterministik: plaintext sama → ciphertext berbeda
  //
  //    Format output: "<base64_iv>:<base64_ciphertext>"
  // ─────────────────────────────────────────────────────────

  // Generate kunci AES-256 baru (32 byte acak via Random.secure())
  // Dipanggil hanya sekali saat instalasi pertama, lalu disimpan di Keystore
  static String generateAesKey() {
    final random = Random.secure();
    final keyBytes = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    return base64Url.encode(keyBytes);
  }

  // Enkripsi data menggunakan AES-256-GCM
  // [keyBase64] : kunci 32-byte dalam format Base64 (dari secure storage)
  // [plaintext] : data yang akan dienkripsi
  // Returns     : "ivBase64:ciphertextBase64"
  static String encryptAES(String plaintext, String keyBase64) {
    try {
      // Decode kunci dari Base64
      final keyBytes = base64Url.decode(keyBase64);
      final key      = enc.Key(Uint8List.fromList(keyBytes));

      // Generate IV acak 12 byte setiap kali enkripsi (WAJIB untuk GCM)
      final random   = Random.secure();
      final ivBytes  = Uint8List.fromList(
        List<int>.generate(12, (_) => random.nextInt(256)),
      );
      final iv       = enc.IV(ivBytes);

      // Enkripsi dengan AES-256-GCM
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final encrypted = encrypter.encrypt(plaintext, iv: iv);

      // Format: "iv:ciphertext" — keduanya dalam Base64
      return '${base64Url.encode(ivBytes)}:${encrypted.base64}';
    } catch (e) {
      // Fallback: jika enkripsi gagal (misal kunci rusak), return placeholder
      // Ini tidak akan terjadi dalam kondisi normal
      return 'ERR:${base64.encode(utf8.encode(plaintext))}';
    }
  }

  // Dekripsi data AES-256-GCM
  // [ciphertext]: format "ivBase64:ciphertextBase64"
  // [keyBase64] : kunci 32-byte dalam format Base64 (dari secure storage)
  static String decryptAES(String ciphertext, String keyBase64) {
    try {
      // Tangani format error dari enkripsi
      if (ciphertext.startsWith('ERR:')) {
        return utf8.decode(base64.decode(ciphertext.substring(4)));
      }

      // Pisahkan IV dan ciphertext
      final parts = ciphertext.split(':');
      if (parts.length != 2) return '[Invalid]';

      final ivBytes  = base64Url.decode(parts[0]);
      final keyBytes = base64Url.decode(keyBase64);

      final key      = enc.Key(Uint8List.fromList(keyBytes));
      final iv       = enc.IV(Uint8List.fromList(ivBytes));

      // Dekripsi
      final encrypter  = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final decrypted  = encrypter.decrypt64(parts[1], iv: iv);

      return decrypted;
    } catch (e) {
      return '[Decryption Failed]';
    }
  }

  // ─────────────────────────────────────────────────────────
  // 3. CAESAR CIPHER — DEMO KRIPTOGRAFI KLASIK (TIDAK AMAN)
  //    Hanya untuk demonstrasi perbandingan di Security Demo Screen
  //    Menunjukkan KELEMAHAN kriptografi klasik vs modern
  // ─────────────────────────────────────────────────────────
  static String caesarEncrypt(String text, int shift) {
    // PERINGATAN: Caesar cipher TIDAK AMAN untuk produksi!
    return text.split('').map((char) {
      if (RegExp(r'[0-9]').hasMatch(char)) {
        return ((int.parse(char) + shift) % 10).toString();
      }
      return char;
    }).join();
  }

  static String caesarDecrypt(String text, int shift) {
    return caesarEncrypt(text, 10 - shift);
  }

  // ─────────────────────────────────────────────────────────
  // 4. SESSION TOKEN GENERATOR
  //    Random.secure() — cryptographically secure random
  // ─────────────────────────────────────────────────────────
  static String generateSessionToken() {
    final random = Random.secure();
    final bytes  = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  // ─────────────────────────────────────────────────────────
  // 5. VALIDASI & SANITASI INPUT
  //    Mencegah injection dan input berbahaya
  // ─────────────────────────────────────────────────────────

  // PIN: hanya 4-6 digit angka
  static bool isValidPin(String pin) =>
      RegExp(r'^\d{4,6}$').hasMatch(pin);

  // Nominal: positif, tidak nol, max Rp10jt
  static bool isValidAmount(String amount) {
    final value = double.tryParse(amount);
    return value != null && value > 0 && value <= 10000000;
  }

  // Nomor HP: format Indonesia 08xx atau +628xx
  static bool isValidPhoneNumber(String phone) =>
      RegExp(r'^(08|\+628)\d{8,11}$').hasMatch(phone);

  // Nama: 2-50 karakter, huruf dan spasi saja
  static bool isValidName(String name) =>
      name.trim().length >= 2 &&
      name.trim().length <= 50 &&
      RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(name.trim());

  // Hapus karakter berbahaya (SQL injection, XSS prevention)
  static String sanitizeInput(String input) =>
      input.replaceAll(RegExp(r'''[<>"';\\]'''), '').trim();
}
