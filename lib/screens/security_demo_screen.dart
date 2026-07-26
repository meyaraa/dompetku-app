// lib/screens/security_demo_screen.dart
// ============================================================
// SCREEN 4: DEMO KEAMANAN (Redesigned - Light Mode)
// Menunjukkan perbandingan: Plaintext vs Encrypted vs Hashed
// Untuk memenuhi syarat soal: "perbandingan risiko sebelum & sesudah mitigasi"
// Juga menampilkan: Caesar Cipher (klasik) vs SHA-256/AES (modern)
// ============================================================

import 'package:flutter/material.dart';
import '../services/security_service.dart';
import '../models/transaction_model.dart';


class SecurityDemoScreen extends StatefulWidget {
  const SecurityDemoScreen({super.key});

  @override
  State<SecurityDemoScreen> createState() => _SecurityDemoScreenState();
}

class _SecurityDemoScreenState extends State<SecurityDemoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _inputController = TextEditingController(text: '1234');

  String _hashResult = '';
  String _encryptResult = '';
  String _caesarResult = '';
  String _decryptResult = '';

  // --- Warna Tema Light Mode ---
  static const Color _bg = Color(0xFFF8F9FA);
  static const Color _white = Colors.white;
  static const Color _blueAccent = Color(0xFF2F65FF);
  static const Color _red = Color(0xFFE74C3C);
  static const Color _green = Color(0xFF2ECC71);
  static const Color _orange = Color(0xFFF39C12);
  static const Color _textDark = Color(0xFF2C3E50);
  static const Color _textGrey = Color(0xFF7F8C8D);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _runDemo();
  }

  // Kunci demo STATIS — hanya untuk visualisasi, bukan enkripsi data nyata
  // Kunci produksi disimpan di Android Keystore via CryptoKeyService
  static const _demoKey =
      'DEMO_KEY_VISUALIZATION_ONLY_NOT_USED_FOR_REAL_DATA_32B';

  Future<void> _runDemo() async {
    final input = _inputController.text;
    // encryptAES & decryptAES sinkron — terima kunci sebagai parameter
    final encrypted = SecurityService.encryptAES(input, _demoKey);
    final decrypted = SecurityService.decryptAES(encrypted, _demoKey);
    setState(() {
      _hashResult    = SecurityService.hashPin(input);
      _encryptResult = encrypted;
      _caesarResult  = SecurityService.caesarEncrypt(input, 3);
      _decryptResult = decrypted;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0.5,
        centerTitle: true,
        title: const Text('Demo Keamanan',
            style: TextStyle(
                color: _textDark, fontSize: 18, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: _textGrey),
            onPressed: () {},
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: _blueAccent,
          indicatorWeight: 3,
          labelColor: _blueAccent,
          unselectedLabelColor: _textGrey,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Plaintext\nvs Enkripsi'),
            Tab(text: 'Klasik\nvs Modern'),
            Tab(text: 'Storage\nPerbandingan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPlaintextVsEncrypted(),
          _buildClassicVsModern(),
          _buildStorageComparison(),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // TAB 1: Plaintext vs Encrypted
  // ─────────────────────────────────────────────
  Widget _buildPlaintextVsEncrypted() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('SEBELUM MITIGASI: DATA PLAINTEXT', _red, Icons.lock_open_rounded),
          const SizedBox(height: 12),
          // Boks Plaintext (Merah)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _red.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _red.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('DATABASE_STORAGE_V1', style: TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
                    Text('VULNERABLE', style: TextStyle(color: _red, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(height: 24),
                _plainTextRow('PIN: ', '1234'),
                const SizedBox(height: 6),
                _plainTextRow('Saldo: ', 'Rp 5.000.000'),
                const SizedBox(height: 6),
                _plainTextRow('Nomor Tujuan: ', '089876543210'),
                const SizedBox(height: 6),
                _plainTextRow('Jumlah Transfer: ', '500000'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _warningBox('Risiko: Siapapun yang mengakses penyimpanan device dapat membaca data sensitif ini secara langsung!'),

          const SizedBox(height: 32),
          _sectionTitle('SESUDAH MITIGASI: DATA TERENKRIPSI', _green, Icons.lock_rounded),
          const SizedBox(height: 16),

          // Input interaktif (Modern Style)
          const Text('COBA INPUT TEKS', style: TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: TextField(
              controller: _inputController,
              style: const TextStyle(color: _textDark, fontSize: 16, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border: InputBorder.none,
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: InkWell(
                    onTap: _runDemo,
                    child: Container(
                      decoration: BoxDecoration(color: _blueAccent, borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.keyboard_double_arrow_right_rounded, color: _white),
                    ),
                  ),
                ),
              ),
              onChanged: (_) => _runDemo(),
            ),
          ),
          const SizedBox(height: 20),

          // Hasil
          _demoRow('Input (plaintext)', _inputController.text, _white, _textDark),
          _demoRow('SHA-256 Hash', _hashResult, const Color(0xFFF4F6FF), _textDark, overflow: true),
          _demoRow('AES-256-GCM Encrypted', _encryptResult, const Color(0xFFF0FDF4), _textDark, overflow: true, boldValue: true),
          _demoRow('Decrypted (kunci benar)', _decryptResult, const Color(0xFFF0FDF4), _green, boldValue: true),
          
          const SizedBox(height: 8),
          _successBox('Keuntungan: Data terenkripsi tidak bisa dibaca tanpa kunci dekripsi. Hash tidak bisa di-reverse, menjamin integritas.'),
        ],
      ),
    );
  }

  Widget _plainTextRow(String label, String value) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(color: _textGrey, fontSize: 14),
        children: [
          TextSpan(text: value, style: const TextStyle(color: _red, fontWeight: FontWeight.bold))
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // TAB 2: Kriptografi Klasik vs Modern
  // ─────────────────────────────────────────────
  Widget _buildClassicVsModern() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Kriptografi Klasik: Caesar Cipher', _orange, Icons.history_edu_rounded, size: 16),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _orange.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Input:', style: TextStyle(color: _textGrey)), Text(_inputController.text, style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold))]),
                const SizedBox(height: 12),
                const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Shift:', style: TextStyle(color: _textGrey)), Text('3', style: TextStyle(color: _textDark, fontWeight: FontWeight.bold))]),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Output:', style: TextStyle(color: _textGrey)), Text(_caesarResult, style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold))]),
                const Divider(height: 32),
                const Text('Cara kerja: Setiap digit digeser +3', style: TextStyle(color: _textGrey, fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _listWarningBox(
            'KELEMAHAN UTAMA',
            ['Hanya 25 kemungkinan kunci (sangat terbatas)', 'Sangat mudah di-brute force dalam hitungan detik', 'Tidak aman untuk data sensitif finansial', 'Bisa dipecahkan dengan analisis frekuensi dasar'],
            _red,
          ),

          const SizedBox(height: 40),
          _sectionTitle('Kriptografi Modern: SHA-256 + AES', _blueAccent, Icons.security_rounded, size: 16),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _blueAccent.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _blueAccent.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('INPUT DATA', style: TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(8)),
                  child: Text(_inputController.text, style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),
                const Text('SHA-256 HASH', style: TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(8)),
                  child: Text('${_hashResult.substring(0, 32)}...', style: const TextStyle(color: _textDark, fontFamily: 'monospace')),
                ),
                const SizedBox(height: 16),
                const Text('AES ENCRYPTED', style: TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(8)),
                  child: Text(_encryptResult, style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const Divider(height: 32),
                _bulletText('SHA-256: One-way function (tidak bisa dibalikkan)'),
                _bulletText('AES: Symmetric encryption (butuh kunci 256-bit)'),
                _bulletText('Kunci Ruang: 2^256 kombinasi'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _listWarningBox(
            'KEUNGGULAN MODERN',
            ['Collision-resistant & ultra secure', 'Standar enkripsi industri perbankan', 'Mustahil di-brute force (butuh jutaan tahun)', 'Digunakan di SSL/TLS & VPN global'],
            _green,
          ),
        ],
      ),
    );
  }

  Widget _bulletText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: _blueAccent, fontWeight: FontWeight.bold)),
          Expanded(child: Text(text, style: const TextStyle(color: _textDark, fontSize: 12))),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // TAB 3: Storage Comparison
  // ─────────────────────────────────────────────
  Widget _buildStorageComparison() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: _blueAccent, size: 24),
              SizedBox(width: 8),
              Text('Simulasi Penyimpanan Device', style: TextStyle(color: _textDark, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Perbandingan data di penyimpanan lokal device sebelum dan sesudah enkripsi diterapkan.',
            style: TextStyle(color: _textGrey, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 32),

          // BEFORE
          _sectionTitle('SEBELUM: SHAREDPREFERENCES TERBUKA', _red, Icons.cancel),
          const SizedBox(height: 12),
          ...StorageComparison.plaintextExample.entries.map(
            (e) => _storageRow(e.key, e.value, false),
          ),
          const SizedBox(height: 12),
          _warningBox('Bahaya: Jika device di-root atau menggunakan ADB, semua data bisa dilihat dengan mudah!'),

          const SizedBox(height: 32),

          // AFTER
          _sectionTitle('SESUDAH: TERENKRIPSI & HASHED', _green, Icons.check_circle),
          const SizedBox(height: 12),
          ...StorageComparison.encryptedExample.entries.map(
            (e) => _storageRow(e.key, e.value, true),
          ),
          const SizedBox(height: 12),
          _successBox('Aman: Meskipun data berhasil diakses, tidak ada informasi sensitif yang terbaca!'),
          const SizedBox(height: 20),

          const SizedBox(height: 32),
          _sectionTitle('RISIKO JARINGAN (WIFI PUBLIK)', _orange, Icons.wifi_tethering_error_rounded),
          const SizedBox(height: 12),
          
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _orange.withValues(alpha: 0.3)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tanpa HTTPS (HTTP Biasa):', style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 12)),
                SizedBox(height: 4),
                Text('GET /transfer?to=089876&amount=500000', style: TextStyle(color: _red, fontFamily: 'monospace', fontSize: 11)),
                Text('[DATA TERLIHAT di WiFi sniffing!]', style: TextStyle(color: _red, fontSize: 11, fontStyle: FontStyle.italic)),
                
                Divider(height: 24),
                
                Text('Dengan HTTPS / TLS:', style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 12)),
                SizedBox(height: 4),
                Text('Encrypted packet: 7a8b9c2d...', style: TextStyle(color: _green, fontFamily: 'monospace', fontSize: 11)),
                Text('[TIDAK TERBACA oleh attacker]', style: TextStyle(color: _green, fontSize: 11, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _warningBox('Man-in-the-Middle attack bisa mencuri data jika memakai WiFi Publik tanpa HTTPS. Jaringan seluler 2G (GSM) juga rentan terhadap alat penyadap IMSI Catcher.'),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // HELPER WIDGETS
  // ─────────────────────────────────────────────
  Widget _sectionTitle(String text, Color color, IconData icon, {double size = 13}) {
    return Row(
      children: [
        Icon(icon, color: color, size: size + 6),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: size)),
        ),
      ],
    );
  }

  Widget _demoRow(String label, String value, Color bgColor, Color textColor, {bool overflow = false, bool boldValue = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _textGrey, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
                color: textColor, 
                fontSize: 13, 
                fontFamily: 'monospace',
                fontWeight: boldValue ? FontWeight.bold : FontWeight.normal
            ),
            maxLines: overflow ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _warningBox(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: _red, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: _red, fontSize: 12, height: 1.4))),
        ],
      ),
    );
  }

  Widget _successBox(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _blueAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_box_rounded, color: _blueAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: _blueAccent, fontSize: 12, height: 1.4))),
        ],
      ),
    );
  }

  Widget _listWarningBox(String title, List<String> items, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(color == _red ? Icons.warning_rounded : Icons.check_circle_rounded, color: color, size: 18),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(color == _red ? '• ' : '✓ ', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                Expanded(child: Text(item, style: const TextStyle(color: _textDark, fontSize: 12))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _storageRow(String key, String value, bool isEncrypted) {
    Color color = isEncrypted ? _green : _red;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.1),
            radius: 18,
            child: Icon(isEncrypted ? Icons.shield_outlined : Icons.lock_outline, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(key, style: const TextStyle(color: _textGrey, fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(value,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}