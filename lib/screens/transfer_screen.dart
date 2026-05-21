// lib/screens/transfer_screen.dart
// ============================================================
// SCREEN 3: TRANSFER DANA — Redesigned (Light Mode)
// Logika keamanan tidak diubah:
//   - Validasi input nomor HP (format Indonesia)
//   - Validasi nominal (tidak nol, tidak negatif, tidak melebihi saldo)
//   - Sanitasi input (cegah injection)
//   - Data sensitif disimpan terenkripsi
//   - Konfirmasi PIN sebelum transaksi
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/security_service.dart';
import '../services/session_manager.dart';
import '../services/wallet_service.dart';

class TransferScreen extends StatefulWidget {
  final WalletService walletService;
  final SessionManager sessionManager;

  const TransferScreen({
    super.key,
    required this.walletService,
    required this.sessionManager,
  });

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  final _pinController = TextEditingController();

  String _phoneError = '';
  String _amountError = '';
  bool _isProcessing = false;

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // ── Tema warna light ──────────────────────────
  static const Color _bg       = Color(0xFFF5F6FA);
  static const Color _accent   = Color(0xFF2563EB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF9098B1);
  static const Color _white    = Colors.white;

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    _descController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // VALIDASI SEMUA INPUT — logika tidak diubah
  // ─────────────────────────────────────────────
  bool _validateInputs() {
    bool isValid = true;

    final phone = _phoneController.text.trim();
    if (!SecurityService.isValidPhoneNumber(phone)) {
      setState(() => _phoneError = 'Format: 08xx atau +628xx (10-13 digit)');
      isValid = false;
    } else {
      setState(() => _phoneError = '');
    }

    final amount = _amountController.text.trim();
    if (!SecurityService.isValidAmount(amount)) {
      setState(() => _amountError = 'Nominal tidak valid (Rp 1 - Rp 10.000.000)');
      isValid = false;
    } else if (double.parse(amount) > WalletService.dummyUser.balance) {
      setState(() => _amountError = 'Saldo tidak mencukupi');
      isValid = false;
    } else {
      setState(() => _amountError = '');
    }

    return isValid;
  }

  // ─────────────────────────────────────────────
  // KONFIRMASI PIN — logika tidak diubah
  // ─────────────────────────────────────────────
  void _showPinConfirmation() {
    if (!_validateInputs()) return;

    final phone  = SecurityService.sanitizeInput(_phoneController.text.trim());
    final amount = double.parse(_amountController.text.trim());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Konfirmasi Transfer',
          style: TextStyle(
            color: _textDark,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryRow('Tujuan', phone),
            _summaryRow('Nominal', _currencyFormat.format(amount)),
            const Divider(height: 20),
            const Text(
              'Masukkan PIN untuk konfirmasi:',
              style: TextStyle(color: _textGrey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                color: _textDark,
                letterSpacing: 4,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: _bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _accent, width: 2),
                ),
                hintText: '••••',
                hintStyle: const TextStyle(color: _textGrey),
                prefixIcon: const Icon(Icons.lock_outline_rounded,
                    color: _accent, size: 18),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _pinController.clear();
              Navigator.pop(context);
            },
            child: const Text('Batal', style: TextStyle(color: _textGrey)),
          ),
          ElevatedButton(
            onPressed: _isProcessing
                ? null
                : () => _processTransfer(phone, amount),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Kirim',
                    style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // PROSES TRANSFER — logika tidak diubah
  // ─────────────────────────────────────────────
  void _processTransfer(String phone, double amount) async {
    final pin = _pinController.text.trim();
    if (!SecurityService.verifyPin(pin, WalletService.dummyUser.pinHash)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ PIN salah!'),
          backgroundColor: Colors.red,
        ),
      );
      _pinController.clear();
      return;
    }

    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(seconds: 1));

    final desc = SecurityService.sanitizeInput(
      _descController.text.isEmpty ? 'Transfer' : _descController.text,
    );

    final success = widget.walletService.transfer(
      recipientPhone: phone,
      amount: amount,
      description: desc,
    );

    if (!mounted) return;
    _pinController.clear();
    Navigator.pop(context);

    if (success) {
      widget.sessionManager.refreshSession();
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Transfer ${_currencyFormat.format(amount)} berhasil!'),
            backgroundColor: const Color(0xFF2ECC71),
          ),
        );
      }
    }
    setState(() => _isProcessing = false);
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: _textGrey, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // BUILD UI
  // ─────────────────────────────────────────────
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
              color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Transfer Dana',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_rounded,
                    color: _accent.withValues(alpha: 0.8), size: 13),
                const SizedBox(width: 4),
                Text(
                  'ENCRYPTED',
                  style: TextStyle(
                    color: _accent.withValues(alpha: 0.9),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Kontak Cepat ───────────────────────
                  _buildQuickContacts(),
                  const SizedBox(height: 24),

                  // ── Form Fields ────────────────────────
                  _buildFormField(
                    label: 'NOMOR TUJUAN (HP)',
                    controller: _phoneController,
                    hint: '08xx atau +628xx',
                    icon: Icons.smartphone_rounded,
                    keyboardType: TextInputType.phone,
                    error: _phoneError,
                    onChanged: (_) {
                      if (_phoneError.isNotEmpty) {
                        setState(() => _phoneError = '');
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  _buildFormField(
                    label: 'NOMINAL TRANSFER',
                    controller: _amountController,
                    hint: 'Contoh: 100000',
                    icon: Icons.account_balance_wallet_outlined,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    error: _amountError,
                    onChanged: (_) {
                      if (_amountError.isNotEmpty) {
                        setState(() => _amountError = '');
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  _buildFormField(
                    label: 'KETERANGAN (OPSIONAL)',
                    controller: _descController,
                    hint: 'Misal: Bayar utang',
                    icon: Icons.notes_rounded,
                    keyboardType: TextInputType.text,
                    maxLength: 50,
                  ),
                  const SizedBox(height: 20),

                  // ── Info Keamanan ───────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha:0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: _accent.withValues(alpha:0.7), size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Data nomor & nominal akan dienkripsi sebelum disimpan. PIN diperlukan untuk konfirmasi.',
                            style: TextStyle(
                              color: _accent.withValues(alpha:0.85),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Tombol Transfer (sticky bottom) ──────────
          Container(
            color: _white,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _showPinConfirmation,
                icon: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
                label: const Text(
                  'Transfer Sekarang',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Kontak cepat (Terakhir Ditransfer & Favorit) ──
  Widget _buildQuickContacts() {
    return Row(
      children: [
        Expanded(
          child: _contactCard(
            icon: Icons.history_rounded,
            label: 'Terakhir Ditransfer',
            name: 'Fahreza Fatih',
            initials: 'BS',
            color: const Color(0xFF2563EB),
            onTap: () => _phoneController.text = '081234567890',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _contactCard(
            icon: Icons.star_border_rounded,
            label: 'Favorit',
            name: 'Andi Nasution',
            initials: 'AN',
            color: Colors.orange,
            onTap: () => _phoneController.text = '089876543210',
          ),
        ),
      ],
    );
  }

  Widget _contactCard({
    required IconData icon,
    required String label,
    required String name,
    required String initials,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _textGrey, size: 18),
          const SizedBox(height: 6),
          Text(label,
              style:
                  const TextStyle(color: _textGrey, fontSize: 11)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha:0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: color,
                    child: Text(
                      initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      name,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Form field dengan label kapital & card putih ──
  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
    String error = '',
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _textGrey,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: maxLength,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            style: const TextStyle(
              color: _textDark,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: hint,
              hintStyle: const TextStyle(color: _textGrey, fontSize: 14),
              prefixIcon: Icon(icon, color: _textGrey, size: 20),
              filled: true,
              fillColor: Colors.transparent,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _accent, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 16),
            ),
          ),
        ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style:
                  const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ),
      ],
    );
  }
}