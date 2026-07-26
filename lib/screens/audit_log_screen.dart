// lib/screens/audit_log_screen.dart
// Menampilkan riwayat event keamanan — bukti P6 untuk laporan

import 'package:flutter/material.dart';
import '../services/audit_log_service.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  static const Color _bg       = Color(0xFFF3F4F6);
  static const Color _white    = Colors.white;
  static const Color _textDark = Color(0xFF1C1C1E);
  static const Color _textGrey = Color(0xFF8E8E93);
  static const Color _success  = Color(0xFF30D158);
  static const Color _danger   = Color(0xFFFF453A);
  static const Color _orange   = Color(0xFFFF9F0A);
  static const Color _accent   = Color(0xFF0A84FF);

  List<AuditLogEntry> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final logs = await AuditLogService.getLogs();
    if (mounted) setState(() { _logs = logs; _isLoading = false; });
  }

  Color _colorForType(AuditEventType type) {
    switch (type) {
      case AuditEventType.loginSuccess:
      case AuditEventType.transferSuccess:
      case AuditEventType.topUpSuccess:
      case AuditEventType.registrationSuccess:
      case AuditEventType.tokenValidated:
        return _success;
      case AuditEventType.loginFailed:
      case AuditEventType.transferFailed:
      case AuditEventType.dataDeleted:
        return _danger;
      case AuditEventType.loginLocked:
        return _orange;
      case AuditEventType.pinChanged:
      case AuditEventType.securitySettingsOpened:
        return _accent;
      default:
        return _textGrey;
    }
  }

  IconData _iconForType(AuditEventType type) {
    switch (type) {
      case AuditEventType.loginSuccess:
      case AuditEventType.loginFailed:
      case AuditEventType.loginLocked:
        return Icons.login_rounded;
      case AuditEventType.logoutManual:
      case AuditEventType.logoutTimeout:
      case AuditEventType.logoutAllSessions:
        return Icons.logout_rounded;
      case AuditEventType.transferSuccess:
      case AuditEventType.transferFailed:
        return Icons.send_rounded;
      case AuditEventType.topUpSuccess:
        return Icons.add_circle_outline_rounded;
      case AuditEventType.pinChanged:
        return Icons.lock_reset_rounded;
      case AuditEventType.dataDeleted:
        return Icons.delete_forever_rounded;
      case AuditEventType.tokenValidated:
        return Icons.vpn_key_rounded;
      case AuditEventType.registrationSuccess:
        return Icons.person_add_rounded;
      default:
        return Icons.shield_rounded;
    }
  }

  String _formatTime(DateTime dt) {
    final now  = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1)  return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours   < 24) return '${diff.inHours} jam lalu';

    return '${dt.day.toString().padLeft(2,'0')}/'
           '${dt.month.toString().padLeft(2,'0')}/'
           '${dt.year}  '
           '${dt.hour.toString().padLeft(2,'0')}:'
           '${dt.minute.toString().padLeft(2,'0')}';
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
        title: const Text('Audit Log Keamanan',
            style: TextStyle(color: Color(0xFF1C1C1E),
                fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF0A84FF)),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadLogs();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _logs.isEmpty
              ? _buildEmpty()
              : _buildLogList(),
    );
  }

  Widget _buildEmpty() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.history_rounded, color: _textGrey.withValues(alpha: 0.4), size: 56),
      const SizedBox(height: 12),
      const Text('Belum ada event keamanan',
          style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14)),
      const SizedBox(height: 4),
      const Text('Log akan muncul setelah login, transfer, dll.',
          style: TextStyle(color: Color(0xFF8E8E93), fontSize: 12)),
    ]),
  );

  Widget _buildLogList() => Column(
    children: [
      // Info banner
      Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(Icons.info_outline_rounded, color: _accent, size: 16),
          const SizedBox(width: 8),
          const Expanded(child: Text(
            'Log tidak menyimpan PIN, nominal, atau nomor HP. Hanya jenis event dan waktu.',
            style: TextStyle(color: Color(0xFF0A84FF), fontSize: 11, height: 1.4),
          )),
        ]),
      ),

      // Jumlah log
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${_logs.length} event tercatat',
                style: const TextStyle(color: Color(0xFF8E8E93),
                    fontSize: 11, fontWeight: FontWeight.w600)),
            Text('Maks. ${AuditLogService.maxLogs} event',
                style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 11)),
          ],
        ),
      ),
      const SizedBox(height: 8),

      // Daftar log
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: _logs.length,
          itemBuilder: (_, i) {
            final log   = _logs[i];
            final color = _colorForType(log.type);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Row(children: [
                // Ikon event
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_iconForType(log.type), color: color, size: 20),
                ),
                const SizedBox(width: 12),

                // Label + deskripsi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.typeLabel,
                          style: TextStyle(
                              color: _textDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                      if (log.description.isNotEmpty)
                        Text(log.description,
                            style: const TextStyle(
                                color: Color(0xFF8E8E93), fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),

                // Waktu + status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_formatTime(log.timestamp),
                        style: const TextStyle(
                            color: Color(0xFF8E8E93), fontSize: 10)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (log.isSuccess ? _success : _danger)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        log.isSuccess ? 'Sukses' : 'Gagal',
                        style: TextStyle(
                          color: log.isSuccess ? _success : _danger,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
            );
          },
        ),
      ),
    ],
  );
}
