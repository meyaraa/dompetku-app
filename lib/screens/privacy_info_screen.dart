// lib/screens/privacy_info_screen.dart
// ============================================================
// SCREEN INFO PRIVASI — DompetKu (F7)
//
// Menjelaskan secara transparan:
//   • Data apa yang dikumpulkan & disimpan
//   • Di mana data disimpan (Android Keystore)
//   • Izin apa yang digunakan dan alasannya
//   • Hak pengguna (hapus data kapan saja)
//   • Tidak ada data yang dikirim ke server
// ============================================================

import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class PrivacyInfoScreen extends StatefulWidget {
  const PrivacyInfoScreen({super.key});

  @override
  State<PrivacyInfoScreen> createState() => _PrivacyInfoScreenState();
}

class _PrivacyInfoScreenState extends State<PrivacyInfoScreen> {
  // Warna tema
  static const Color _bg       = Color(0xFFF3F4F6);
  static const Color _white    = Colors.white;
  static const Color _accent   = Color(0xFF0A84FF);
  // static const Color _textDark = Color(0xFF1C1C1E);
  static const Color _textGrey = Color(0xFF8E8E93);
  static const Color _success  = Color(0xFF30D158);
  static const Color _orange   = Color(0xFFFF9F0A);
  static const Color _purple   = Color(0xFFBF5AF2);

  String _registeredAt = '-';

  @override
  void initState() {
    super.initState();
    _loadRegisteredAt();
  }

  Future<void> _loadRegisteredAt() async {
    final at = await StorageService.getRegisteredAt();
    if (at != null && mounted) {
      final dt = DateTime.tryParse(at);
      if (dt != null) {
        setState(() {
          _registeredAt =
              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1C1C1E), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Info Privasi & Izin',
          style: TextStyle(
              color: Color(0xFF1C1C1E),
              fontWeight: FontWeight.bold,
              fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Pernyataan Umum ───────────────────────
            _card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                     Icon(Icons.shield_rounded,
                          color: Color(0xFF0A84FF), size: 20),
                      SizedBox(width: 8),
                      Text('Komitmen Privasi Kami',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF1C1C1E))),
                    ]),
                    const SizedBox(height: 10),
                    const Text(
                      'DompetKu adalah aplikasi simulasi yang beroperasi sepenuhnya secara offline. Semua data tersimpan hanya di perangkat Anda menggunakan Android Keystore — tidak ada data yang dikirim ke server manapun.',
                      style: TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 13,
                          height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Icon(Icons.circle, color: Color(0xFF30D158), size: 8),
                      const SizedBox(width: 8),
                      Text('Terdaftar: $_registeredAt',
                          style: const TextStyle(
                              color: Color(0xFF30D158),
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Data yang Disimpan ────────────────────
            _sectionLabel('DATA YANG DIKUMPULKAN & DISIMPAN'),
            _card(
              child: Column(children: [
                _dataRow(
                  icon: Icons.person_rounded,
                  iconColor: _accent,
                  title: 'Nama Lengkap',
                  detail: 'Tersimpan plaintext (tidak sensitif)',
                  location: 'Android Keystore',
                  tujuan: 'Ditampilkan di header aplikasi',
                ),
                _divider(),
                _dataRow(
                  icon: Icons.smartphone_rounded,
                  iconColor: _orange,
                  title: 'Nomor HP',
                  detail: 'Terenkripsi AES-256-GCM',
                  location: 'Android Keystore',
                  tujuan: 'Identitas akun & tujuan transfer',
                  encrypted: true,
                ),
                _divider(),
                _dataRow(
                  icon: Icons.lock_rounded,
                  iconColor: _purple,
                  title: 'PIN',
                  detail: 'SHA-256 hash + salt (tidak tersimpan aslinya)',
                  location: 'Android Keystore',
                  tujuan: 'Autentikasi login',
                  hashed: true,
                ),
                _divider(),
                _dataRow(
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: _success,
                  title: 'Saldo',
                  detail: 'Terenkripsi AES-256-GCM',
                  location: 'Android Keystore',
                  tujuan: 'Menampilkan saldo di dashboard',
                  encrypted: true,
                ),
                _divider(),
                _dataRow(
                  icon: Icons.receipt_long_rounded,
                  iconColor: _textGrey,
                  title: 'Riwayat Transaksi',
                  detail: 'Data sensitif terenkripsi AES-256-GCM',
                  location: 'Memori sesi (tidak persisten)',
                  tujuan: 'Menampilkan riwayat transaksi',
                  encrypted: true,
                  note: 'Hilang saat aplikasi ditutup',
                ),
                _divider(),
                _dataRow( 
                  icon: Icons.vpn_key_rounded,
                  iconColor: Color(0xFFFF453A),
                  title: 'Kunci AES-256',
                  detail: 'Tersimpan di hardware TEE',
                  location: 'Android Keystore (hardware-backed)',
                  tujuan: 'Mengenkripsi & mendekripsi data sensitif',
                  encrypted: true,
                  note: 'Tidak dapat diekstrak dari Keystore',
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Izin yang Digunakan ───────────────────
            _sectionLabel('IZIN YANG DIMINTA APLIKASI'),
            _card(
              child: Column(children: [
                _permissionRow(
                  icon: Icons.wifi_rounded,
                  iconColor: _accent,
                  permission: 'INTERNET',
                  alasan: 'Tidak digunakan saat ini — dideklarasikan untuk kebutuhan pengembangan masa depan',
                  status: 'Tidak Aktif',
                  statusColor: _orange,
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                'DompetKu tidak meminta izin CAMERA, LOCATION, CONTACTS, SMS, atau izin sensitif lainnya karena tidak diperlukan.',
                style: TextStyle(
                    color: _textGrey,
                    fontSize: 11,
                    height: 1.4),
              ),
            ),
            const SizedBox(height: 20),

            // ── Teknologi Keamanan ────────────────────
            _sectionLabel('TEKNOLOGI KEAMANAN YANG DIGUNAKAN'),
            _card(
              child: Column(children: [
                _techRow('Android Keystore System',
                    'Penyimpanan kunci kriptografi di hardware TEE (Trusted Execution Environment)'),
                _divider(),
                _techRow('AES-256-GCM',
                    'Enkripsi data sensitif dengan kunci 256-bit dan IV acak per operasi'),
                _divider(),
                _techRow('SHA-256 + Salt',
                    'Hashing PIN satu arah — PIN asli tidak pernah tersimpan'),
                _divider(),
                _techRow('flutter_secure_storage',
                    'Library Flutter untuk akses Android Keystore yang aman'),
                _divider(),
                _techRow('HTTPS Enforcement',
                    'Network Security Config memblokir semua koneksi HTTP cleartext'),
                _divider(),
                _techRow('Session Timeout',
                    'Sesi otomatis berakhir setelah 5 menit tidak aktif'),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Hak Pengguna ──────────────────────────
            _sectionLabel('HAK ANDA SEBAGAI PENGGUNA'),
            _card(
              child: Column(children: [
                _rightRow(Icons.visibility_rounded, _accent,
                    'Transparansi',
                    'Anda dapat melihat semua data yang disimpan melalui halaman ini'),
                _divider(),
                _rightRow(Icons.delete_rounded, Color(0xFFFF453A),
                    'Hapus Data',
                    'Hapus seluruh data akun kapan saja dari menu Pengaturan Keamanan → Hapus Semua Data'),
                _divider(),
                _rightRow(Icons.lock_reset_rounded, _orange,
                    'Ganti PIN',
                    'Ubah PIN masuk kapan saja dari menu Pengaturan Keamanan → Ganti PIN'),
                _divider(),
                _rightRow(Icons.offline_bolt_rounded, _success,
                    'Privasi Penuh',
                    'Tidak ada data yang dikirim ke server — semua tersimpan lokal di perangkat Anda'),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Disclaimer ────────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _orange.withValues(alpha: 0.3)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: _orange, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'DompetKu adalah prototipe akademik untuk keperluan pembelajaran keamanan aplikasi mobile. Seluruh data yang ditampilkan adalah data simulasi/dummy. Tidak ada transaksi keuangan nyata yang terjadi.',
                      style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 12,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // WIDGET HELPERS
  // ─────────────────────────────────────────────
  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(text,
            style: const TextStyle(
                color: _textGrey,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8)),
      );

  Widget _card({required Widget child}) => Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: child,
      );

  Widget _divider() => const Divider(height: 1, indent: 16, endIndent: 16);

  Widget _dataRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String detail,
    required String location,
    required String tujuan,
    bool encrypted = false,
    bool hashed = false,
    String? note,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Color(0xFF1C1C1E))),
                  const SizedBox(width: 6),
                  if (encrypted)
                    _badge('AES-256', const Color(0xFF30D158))
                  else if (hashed)
                    _badge('SHA-256', const Color(0xFFBF5AF2)),
                ]),
                const SizedBox(height: 3),
                Text(detail,
                    style: const TextStyle(
                        color: Color(0xFF8E8E93), fontSize: 11)),
                Text('📍 $location',
                    style: const TextStyle(
                        color: Color(0xFF8E8E93), fontSize: 11)),
                Text('🎯 $tujuan',
                    style: const TextStyle(
                        color: Color(0xFF8E8E93), fontSize: 11)),
                if (note != null)
                  Text('⚠️ $note',
                      style: const TextStyle(
                          color: Color(0xFFFF9F0A), fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 9, fontWeight: FontWeight.bold)),
      );

  Widget _permissionRow({
    required IconData icon,
    required Color iconColor,
    required String permission,
    required String alasan,
    required String status,
    required Color statusColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(permission,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Color(0xFF1C1C1E))),
                  const SizedBox(width: 8),
                  _badge(status, statusColor),
                ]),
                const SizedBox(height: 3),
                Text(alasan,
                    style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 11,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _techRow(String title, String desc) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF30D158), size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Color(0xFF1C1C1E))),
                  const SizedBox(height: 2),
                  Text(desc,
                      style: const TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 11,
                          height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _rightRow(IconData icon, Color color, String title, String desc) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: color)),
                  const SizedBox(height: 2),
                  Text(desc,
                      style: const TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 11,
                          height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      );
}
