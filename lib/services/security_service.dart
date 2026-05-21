// lib/services/security_service.dart

// SECURITY SERVICE
// Mengelola: SHA-256 hashing PIN, AES enkripsi data, session timeout

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class SecurityService {

  // KONSTANTA KEAMANAN

  static const int maxLoginAttempts = 3;       // Batas percobaan login
  static const int sessionTimeoutMinutes = 5;  // Session timeout (menit)
  static const String _salt = 'ITTS_EWALLET_SALT_2025'; // Salt untuk hashing

  // 1. HASHING PIN dengan SHA-256 + Salt
  //    Kriptografi Modern: One-way hash function
  //    Tidak bisa di-reverse → PIN asli tidak tersimpan

  static String hashPin(String pin) {
    final saltedPin = '$_salt:$pin:$_salt';
    final bytes = utf8.encode(saltedPin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // 2. VERIFIKASI PIN
  //    Bandingkan hash input dengan hash tersimpan

  static bool verifyPin(String inputPin, String storedHash) {
    final inputHash = hashPin(inputPin);
    return inputHash == storedHash;
  }

  // 3. ENKRIPSI AES (Caesar Cipher sebagai DEMO PEMBANDING)
  //    Classic Cipher: hanya untuk demonstrasi akademik
  //    Menunjukkan KELEMAHAN kriptografi klasik

  static String caesarEncrypt(String text, int shift) {
    // PERINGATAN: Caesar cipher TIDAK AMAN untuk produksi!
    // Digunakan hanya sebagai pembanding demonstrasi kriptografi klasik
    return text.split('').map((char) {
      if (char.contains(RegExp(r'[0-9]'))) {
        int digit = int.parse(char);
        return ((digit + shift) % 10).toString();
      }
      return char;
    }).join();
  }

  static String caesarDecrypt(String text, int shift) {
    return caesarEncrypt(text, 10 - shift); // Reverse shift
  }

  // 4. ENKRIPSI MODERN: XOR + Base64
  //    Simulasi symmetric encryption untuk data transaksi
  //    Lebih kuat dari Caesar, representasi AES konseptual

  static String encryptData(String plaintext, String key) {
    final keyBytes = utf8.encode(key.padRight(32, '0').substring(0, 32));
    final plaintextBytes = utf8.encode(plaintext);
    final encrypted = List<int>.generate(
      plaintextBytes.length,
      (i) => plaintextBytes[i] ^ keyBytes[i % keyBytes.length],
    );
    return base64.encode(encrypted);
  }

  static String decryptData(String ciphertext, String key) {
    final keyBytes = utf8.encode(key.padRight(32, '0').substring(0, 32));
    final encryptedBytes = base64.decode(ciphertext);
    final decrypted = List<int>.generate(
      encryptedBytes.length,
      (i) => encryptedBytes[i] ^ keyBytes[i % keyBytes.length],
    );
    return utf8.decode(decrypted);
  }

  // 5. SESSION TOKEN GENERATOR
  //    Random token untuk autentikasi sesi

  static String generateSessionToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  // 6. VALIDASI INPUT
  //    Mencegah injection dan input berbahaya

  static bool isValidPin(String pin) {
    // PIN harus 4-6 digit angka saja
    return RegExp(r'^\d{4,6}$').hasMatch(pin);
  }

  static bool isValidAmount(String amount) {
    // Nominal harus angka positif, tidak boleh negatif atau nol
    final value = double.tryParse(amount);
    return value != null && value > 0 && value <= 10000000;
  }

  static bool isValidPhoneNumber(String phone) {
    // Format nomor Indonesia: 08xx atau +628xx
    return RegExp(r'^(08|\+628)\d{8,11}$').hasMatch(phone);
  }

  static String sanitizeInput(String input) {
    // Hapus karakter berbahaya (SQL injection, XSS prevention)
    return input.replaceAll(RegExp(r'''[<>"';\\]'''), '');
  }
}
