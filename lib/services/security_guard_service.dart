// lib/services/security_guard_service.dart
// ============================================================
// SECURITY GUARD SERVICE
//   P3 — Root Detection
//   P7 — Screenshot Protection (FLAG_SECURE)
// ============================================================

import 'package:flutter/material.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:safe_device/safe_device.dart';  

class SecurityGuardService {
  static bool _isRooted = false;
  static bool get isRooted => _isRooted;

  // ─────────────────────────────────────────────
  // P3: ROOT DETECTION
  // Dipanggil satu kali di main() sebelum runApp
  // ─────────────────────────────────────────────
  static Future<bool> checkRootStatus() async {
    try {
      _isRooted = await SafeDevice.isJailBroken;
    } catch (_) {
      _isRooted = false;
    }
    return _isRooted;
  }

  // ─────────────────────────────────────────────
  // P7: AKTIFKAN SCREENSHOT PROTECTION
  // Pasang FLAG_SECURE di window Android →
  // layar hitam di screenshot & app switcher
  // ─────────────────────────────────────────────
  static Future<void> enableScreenshotProtection() async {
    try {
      await ScreenProtector.preventScreenshotOn();
    } catch (_) {}
  }

  // Nonaktifkan jika diperlukan (misal: halaman demo)
  static Future<void> disableScreenshotProtection() async {
    try {
      await ScreenProtector.preventScreenshotOff();
    } catch (_) {}
  }
}
