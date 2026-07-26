// lib/screens/root_warning_screen.dart
// Ditampilkan jika device terdeteksi root/jailbreak
// Pengguna bisa lanjut dengan risiko, atau keluar

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_screen.dart';

class RootWarningScreen extends StatelessWidget {
  const RootWarningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Ikon peringatan
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF453A).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.gpp_bad_rounded,
                    color: Color(0xFFFF453A), size: 44),
              ),
              const SizedBox(height: 24),

              const Text('Perangkat Berisiko',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              const Text(
                'DompetKu mendeteksi perangkat Anda telah di-root. '
                'Perangkat yang di-root dapat membahayakan keamanan '
                'data keuangan Anda karena:\n\n'
                '• Aplikasi berbahaya dapat membaca data terenkripsi\n'
                '• Android Keystore bisa diakses tanpa izin\n'
                '• Kontrol keamanan sistem dapat di-bypass',
                style: TextStyle(
                    color: Color(0xFF8E8E93), fontSize: 13, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              // Tetap lanjut (dengan peringatan)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFFF9F0A)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Lanjutkan dengan Risiko',
                    style: TextStyle(color: Color(0xFFFF9F0A), fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Keluar
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => SystemNavigator.pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF453A),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                  child: const Text('Keluar dari Aplikasi',
                      style: TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
