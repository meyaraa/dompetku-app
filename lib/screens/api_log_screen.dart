// lib/screens/api_log_screen.dart
// Menampilkan log request/response Mock API — bukti implementasi S4
// Diakses dari SecuritySettingsScreen atau Dashboard

import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ApiLogScreen extends StatefulWidget {
  const ApiLogScreen({super.key});

  @override
  State<ApiLogScreen> createState() => _ApiLogScreenState();
}

class _ApiLogScreenState extends State<ApiLogScreen> {
  static const Color _bg       = Color(0xFF0F172A);
  static const Color _card     = Color(0xFF1E293B);
  static const Color _success  = Color(0xFF22C55E);
  static const Color _danger   = Color(0xFFEF4444);
  static const Color _accent   = Color(0xFF38BDF8);
  // static const Color _grey     = Color(0xFF64748B);

  bool _isLoading = false;
  ApiResponse? _lastResponse;
  String _lastEndpoint = '';

  Future<void> _runTest(String label, Future<ApiResponse> Function() fn) async {
    setState(() { _isLoading = true; _lastEndpoint = label; });
    final res = await fn();
    setState(() { _isLoading = false; _lastResponse = res; });
  }

  @override
  Widget build(BuildContext context) {
    final token = ApiService.activeToken;
    final logs  = ApiService.requestLog;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Mock API Monitor',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Token aktif
          _section('TOKEN AKTIF'),
          _codeBox(token != null
              ? 'Authorization: Bearer\n${token.substring(0, 32)}...'
              : '— Tidak ada token aktif —'),
          const SizedBox(height: 16),

          // Test buttons
          _section('UJI ENDPOINT'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _testBtn('GET /balance', _accent, () => _runTest(
              'GET /wallet/balance',
              () => ApiService.getBalance(5000000),
            )),
            _testBtn('GET /history', Colors.purple, () => _runTest(
              'GET /wallet/history',
              () => ApiService.getHistory(),
            )),
            _testBtn('POST /transfer ✓', _success, () => _runTest(
              'POST /wallet/transfer (valid)',
              () => ApiService.transfer(
                recipientPhone: '089876543210',
                amount: 50000,
                description: 'Test transfer',
              ),
            )),
            _testBtn('POST /transfer ✗', _danger, () => _runTest(
              'POST /wallet/transfer (invalid amount)',
              () => ApiService.transfer(
                recipientPhone: '089876543210',
                amount: -99999,  // nominal tidak valid
                description: 'Test invalid',
              ),
            )),
            _testBtn('No Token → 401', Colors.orange, () => _runTest(
              'GET /wallet/balance (no token)',
              () async {
                // Simulasi request tanpa token
                final saved = ApiService.activeToken;
                ApiService.clearToken();
                final res = await ApiService.getBalance(0);
                if (saved != null) ApiService.setToken(saved);
                return res;
              },
            )),
            _testBtn('VALIDATE TOKEN', Colors.teal, () => _runTest(
              'GET /auth/validate',
              () => ApiService.validateToken(),
            )),
          ]),
          const SizedBox(height: 16),

          // Last response
          if (_lastResponse != null) ...[
            _section('RESPONSE TERAKHIR: $_lastEndpoint'),
            _responseBox(_lastResponse!),
            const SizedBox(height: 16),
          ],
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8))),

          // Request log
          _section('REQUEST LOG (${logs.length} request)'),
          if (logs.isEmpty)
            _codeBox('Belum ada request. Tekan tombol di atas.')
          else
            ...logs.take(10).map((log) => _logTile(log)),
        ]),
      ),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t, style: const TextStyle(
        color: Color(0xFF64748B), fontSize: 10,
        fontWeight: FontWeight.w700, letterSpacing: 1)),
  );

  Widget _codeBox(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
        color: _card, borderRadius: BorderRadius.circular(10)),
    child: Text(text, style: const TextStyle(
        color: Color(0xFF38BDF8), fontFamily: 'monospace', fontSize: 12)),
  );

  Widget _responseBox(ApiResponse res) {
    final color = res.success ? _success : _danger;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(4)),
            child: Text('${res.statusCode}',
                style: const TextStyle(color: Colors.white,
                    fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          const SizedBox(width: 8),
          Text(res.message, style: TextStyle(color: color, fontSize: 13)),
        ]),
        if (res.data != null) ...[
          const SizedBox(height: 8),
          Text(res.data!.entries
              .map((e) => '  ${e.key}: ${e.value}')
              .join('\n'),
              style: const TextStyle(
                  color: Colors.white70, fontFamily: 'monospace', fontSize: 11)),
        ],
      ]),
    );
  }

  Widget _testBtn(String label, Color color, VoidCallback onTap) =>
      ElevatedButton(
        onPressed: _isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.15),
          foregroundColor: color,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: color.withValues(alpha: 0.4))),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        child: Text(label, style: const TextStyle(fontSize: 11)),
      );

  Widget _logTile(dynamic log) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
        color: _card, borderRadius: BorderRadius.circular(8)),
    child: Row(children: [
      Icon(log.hasToken ? Icons.lock_rounded : Icons.lock_open_rounded,
          color: log.hasToken ? _success : _danger, size: 14),
      const SizedBox(width: 8),
      Expanded(child: Text(log.endpoint,
          style: const TextStyle(color: Colors.white70,
              fontFamily: 'monospace', fontSize: 11))),
      Text(
        '${log.timestamp.hour.toString().padLeft(2,'0')}:'
        '${log.timestamp.minute.toString().padLeft(2,'0')}:'
        '${log.timestamp.second.toString().padLeft(2,'0')}',
        style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
      ),
    ]),
  );
}
