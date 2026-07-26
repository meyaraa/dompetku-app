// lib/screens/security_settings_screen.dart
// ============================================================
// SCREEN PENGATURAN KEAMANAN — DompetKu (F6)
//
// Fitur:
//   • Ganti PIN (validasi PIN lama + kekuatan PIN baru)
//   • Info keamanan akun (waktu registrasi, session aktif)
//   • Logout semua sesi
//   • Hapus semua data lokal (Secure Delete)
//   • Navigasi ke Info Privasi (F7)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';
import '../services/storage_service.dart';
import '../services/session_manager.dart';
import '../services/wallet_service.dart';
import '../services/crypto_key_service.dart';
import 'login_screen.dart';
import 'audit_log_screen.dart';
import '../services/audit_log_service.dart';
import 'privacy_info_screen.dart';

class SecuritySettingsScreen extends StatefulWidget {
  final SessionManager sessionManager;

  const SecuritySettingsScreen({super.key, required this.sessionManager});

  @override
  State<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  // Warna tema — sama dengan dashboard
  static const Color _bg       = Color(0xFFF3F4F6);
  static const Color _white    = Colors.white;
  static const Color _accent   = Color(0xFF0A84FF);
  static const Color _textDark = Color(0xFF1C1C1E);
  static const Color _textGrey = Color(0xFF8E8E93);
  static const Color _danger   = Color(0xFFFF453A);
  static const Color _success  = Color(0xFF30D158);
  static const Color _orange   = Color(0xFFFF9F0A);

  String _registeredAt = '-';

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    final at = await StorageService.getRegisteredAt();
    if (at != null && mounted) {
      final dt = DateTime.tryParse(at);
      if (dt != null) {
        setState(() {
          _registeredAt =
              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        });
      }
    }
  }

  // ─────────────────────────────────────────────
  // DIALOG GANTI PIN
  // ─────────────────────────────────────────────
  void _showChangePinDialog() {
    final oldPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String errorMsg = '';
    int pinStrength = 0;
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(children: [
            Icon(Icons.lock_reset_rounded, color: Color(0xFF0A84FF), size: 22),
            SizedBox(width: 8),
            Text('Ganti PIN',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1C1C1E))),
          ]),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dialogPinField('PIN Lama', oldPinCtrl,
                    Icons.lock_outline_rounded, setS),
                const SizedBox(height: 12),
                _dialogPinField('PIN Baru (4-6 digit)', newPinCtrl,
                    Icons.lock_rounded, setS, onChanged: (v) {
                  // Hitung kekuatan PIN baru
                  if (v.length < 4) {
                    setS(() => pinStrength = 0);
                    return;
                  }
                  final allSame = v.split('').every((c) => c == v[0]);
                  bool isSeq = true;
                  for (int i = 1; i < v.length; i++) {
                    if (int.parse(v[i]) - int.parse(v[i - 1]) != 1) {
                      isSeq = false;
                      break;
                    }
                  }
                  if (allSame || isSeq) {
                    setS(() => pinStrength = 0);
                  } else if (v.length >= 6) {
                    setS(() => pinStrength = 2);
                  } else {
                    setS(() => pinStrength = 1);
                  }
                }),
                if (newPinCtrl.text.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _pinStrengthBar(pinStrength),
                ],
                const SizedBox(height: 12),
                _dialogPinField('Konfirmasi PIN Baru', confirmCtrl,
                    Icons.check_circle_outline_rounded, setS),
                if (errorMsg.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(errorMsg,
                        style: const TextStyle(
                            color: Color(0xFFFF453A), fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal',
                  style: TextStyle(color: Color(0xFF8E8E93))),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      // Verifikasi PIN lama
                      final pinHash = await StorageService.getPinHash();
                      if (pinHash == null ||
                          !SecurityService.verifyPin(
                              oldPinCtrl.text, pinHash)) {
                        setS(() => errorMsg = 'PIN lama tidak sesuai');
                        return;
                      }
                      // Validasi PIN baru
                      if (!SecurityService.isValidPin(newPinCtrl.text)) {
                        setS(() => errorMsg = 'PIN baru harus 4-6 digit angka');
                        return;
                      }
                      if (pinStrength == 0) {
                        setS(
                            () => errorMsg = 'PIN baru terlalu mudah ditebak');
                        return;
                      }
                      if (newPinCtrl.text != confirmCtrl.text) {
                        setS(
                            () => errorMsg = 'Konfirmasi PIN baru tidak cocok');
                        return;
                      }
                      if (oldPinCtrl.text == newPinCtrl.text) {
                        setS(() =>
                            errorMsg = 'PIN baru tidak boleh sama dengan lama');
                        return;
                      }

                      setS(() => isLoading = true);
                      await StorageService.updatePin(newPinCtrl.text);
                      // Update pinHash di activeUser
                      WalletService.activeUser.pinHash =
                          SecurityService.hashPin(newPinCtrl.text);

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        _showSnack('✅ PIN berhasil diubah', _success);
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child:
                          CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Simpan',
                      style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // DIALOG HAPUS SEMUA DATA
  // ─────────────────────────────────────────────
  void _showDeleteAllDialog() {
    final confirmCtrl = TextEditingController();
    bool isLoading = false;
    String errorMsg = '';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(children: [
            Icon(Icons.delete_forever_rounded,
                color: Color(0xFFFF453A), size: 22),
            SizedBox(width: 8),
            Text('Hapus Semua Data',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1C1C1E))),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '⚠️ Tindakan ini TIDAK DAPAT dibatalkan.\n\nSemua data akun, saldo, dan riwayat transaksi akan dihapus permanen dari perangkat.\n\nKunci enkripsi juga akan dihapus — data tidak bisa dipulihkan.',
                  style: TextStyle(
                      color: Color(0xFFFF453A), fontSize: 12, height: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Masukkan PIN untuk konfirmasi:',
                style: TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              _dialogPinField('PIN', confirmCtrl,
                  Icons.lock_outline_rounded, setS),
              if (errorMsg.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(errorMsg,
                    style: const TextStyle(
                        color: Color(0xFFFF453A), fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal',
                  style: TextStyle(color: Color(0xFF8E8E93))),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      final pinHash = await StorageService.getPinHash();
                      if (pinHash == null ||
                          !SecurityService.verifyPin(
                              confirmCtrl.text, pinHash)) {
                        setS(() => errorMsg = 'PIN tidak sesuai');
                        return;
                      }

                      setS(() => isLoading = true);

                      // Hapus semua: storage + kunci AES
                      await StorageService.deleteAllData();
                      WalletService.clearActiveUser();
                      CryptoKeyService.clearCache();
                      widget.sessionManager.logout();

                      if (!mounted) return;

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (_) => false,
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: _danger,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Hapus Semua',
                      style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // LOGOUT
  // ─────────────────────────────────────────────
  void _logout() {
    CryptoKeyService.clearCache();
    widget.sessionManager.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  // ─────────────────────────────────────────────
  // BUILD UI
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final user = WalletService.activeUser;
    final secs = widget.sessionManager.sessionRemainingSeconds;
    final m = secs ~/ 60;
    final s = secs % 60;
    final timerStr =
        '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';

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
          'Pengaturan Keamanan',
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

            // ── Info Akun ─────────────────────────────
            _sectionLabel('INFO AKUN'),
            _infoCard([
              _infoRow(Icons.person_rounded, 'Nama', user.name),
              const Divider(height: 1),
              _infoRow(Icons.smartphone_rounded, 'Nomor HP', user.phone),
              const Divider(height: 1),
              _infoRow(Icons.calendar_today_rounded, 'Terdaftar', _registeredAt),
              const Divider(height: 1),
              _infoRow(Icons.fingerprint_rounded, 'Autentikasi', 'PIN + SHA-256'),
            ]),
            const SizedBox(height: 20),

            // ── Status Sesi ───────────────────────────
            _sectionLabel('STATUS SESI AKTIF'),
            _infoCard([
              _infoRow(Icons.timer_outlined, 'Sisa Waktu Sesi', timerStr,
                  valueColor: secs < 60 ? _danger : _success),
              const Divider(height: 1),
              _infoRow(Icons.vpn_key_rounded, 'Token Sesi',
                  '${widget.sessionManager.sessionToken?.substring(0, 16) ?? '-'}...'),
              const Divider(height: 1),
              _infoRow(Icons.storage_rounded, 'Penyimpanan',
                  'Android Keystore (AES-256-GCM)'),
            ]),
            const SizedBox(height: 20),

            // ── Kelola Keamanan ───────────────────────
            _sectionLabel('KELOLA KEAMANAN'),
            _actionCard([
              _actionTile(
                icon: Icons.lock_reset_rounded,
                iconColor: _accent,
                title: 'Ganti PIN',
                subtitle: 'Ubah PIN masuk akun',
                onTap: _showChangePinDialog,
              ),
              const Divider(height: 1, indent: 56),
              _actionTile(
                icon: Icons.privacy_tip_rounded,
                iconColor: _orange,
                title: 'Info Privasi & Izin',
                subtitle: 'Data yang disimpan dan izin yang digunakan',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PrivacyInfoScreen()),
                ),
              ),
              const Divider(height: 1, indent: 56),
              _actionTile(
                icon: Icons.history_rounded,
                iconColor: const Color(0xFF7C3AED),
                title: 'Audit Log Keamanan',
                subtitle: 'Riwayat event login, transfer, dan perubahan',
                onTap: () async {
                  // Catat bahwa pengaturan keamanan dibuka
                  await AuditLogService.log(
                    type:        AuditEventType.securitySettingsOpened,
                    description: 'Pengguna membuka halaman Audit Log',
                    isSuccess:   true,
                  );
                  if (context.mounted) {
                    Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AuditLogScreen()));
                  }
                },
              ),
              const Divider(height: 1, indent: 56),
              _actionTile(
                icon: Icons.logout_rounded,
                iconColor: _textGrey,
                title: 'Logout',
                subtitle: 'Keluar dan hapus sesi aktif',
                onTap: _logout,
              ),
            ]),
            const SizedBox(height: 20),

            // ── Zona Berbahaya ────────────────────────
            _sectionLabel('ZONA BERBAHAYA'),
            Container(
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _danger.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _actionTile(
                icon: Icons.delete_forever_rounded,
                iconColor: _danger,
                title: 'Hapus Semua Data',
                subtitle:
                    'Hapus akun, saldo, dan riwayat transaksi secara permanen',
                titleColor: _danger,
                onTap: _showDeleteAllDialog,
              ),
            ),
            const SizedBox(height: 8),

            // Penjelasan Secure Delete
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Hapus semua data juga akan menghapus kunci enkripsi AES-256 dari Android Keystore. Data yang sudah terenkripsi tidak dapat dipulihkan.',
                style: TextStyle(
                    color: _textGrey.withValues(alpha: 0.8),
                    fontSize: 11,
                    height: 1.4),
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

  Widget _infoCard(List<Widget> children) => Container(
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
        child: Column(children: children),
      );

  Widget _actionCard(List<Widget> children) => Container(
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
        child: Column(children: children),
      );

  Widget _infoRow(IconData icon, String label, String value,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child:  Row(
        children: [
          Icon(icon, color: _textGrey, size: 18),
          const SizedBox(width: 12),
          Text(label,
              style: const TextStyle(color: _textGrey, fontSize: 13)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: valueColor ?? _textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              color: titleColor ?? _textDark,
              fontWeight: FontWeight.w600,
              fontSize: 14)),
      subtitle: Text(subtitle,
          style: TextStyle(color: _textGrey, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: Color(0xFF8E8E93), size: 20),
    );
  }

  // Field PIN di dalam dialog
  Widget _dialogPinField(String hint, TextEditingController ctrl,
      IconData icon, StateSetter setS,
      {Function(String)? onChanged}) {
    return TextField(
      controller: ctrl,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (v) {
        setS(() {});
        onChanged?.call(v);
      },
      style: const TextStyle(
          color: Color(0xFF1C1C1E),
          letterSpacing: 4,
          fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: TextStyle(
            color: const Color(0xFF8E8E93),
            letterSpacing: 0,
            fontWeight: FontWeight.normal,
            fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF0A84FF), size: 18),
        filled: true,
        fillColor: const Color(0xFFF3F4F6),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
                color: Color(0xFF0A84FF), width: 2)),
      ),
    );
  }

  Widget _pinStrengthBar(int strength) {
    final colors = [
      const Color(0xFFFF453A),
      const Color(0xFFFF9F0A),
      const Color(0xFF30D158)
    ];
    final labels = ['Lemah', 'Sedang', 'Kuat'];
    return Row(
      children: [
        ...List.generate(
            3,
            (i) => Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: i <= strength
                          ? colors[strength]
                          : Colors.grey.shade200,
                    ),
                  ),
                )),
        const SizedBox(width: 8),
        Text(labels[strength],
            style: TextStyle(
                color: colors[strength],
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}
