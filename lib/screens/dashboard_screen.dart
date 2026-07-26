import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/session_manager.dart';
import '../services/wallet_service.dart';
import '../models/transaction_model.dart';
import 'transfer_screen.dart';
import 'security_settings_screen.dart';
import 'privacy_info_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  final SessionManager sessionManager;
  final WalletService walletService;

  const DashboardScreen({
    super.key,
    required this.sessionManager,
    required this.walletService,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _sessionTimer;
  bool _balanceVisible = true;
  int _selectedNav = 0;

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Palet Warna Baru Menyesuaikan Gambar
  static const Color _bg = Color(0xFFF3F4F6); // Latar belakang abu-abu sangat muda
  static const Color _cardBg = Color(0xFF2C2C2E); // Warna kartu gelap
  static const Color _textDark = Color(0xFF1C1C1E);
  static const Color _textGrey = Color(0xFF8E8E93);
  static const Color _white = Colors.white;
  static const Color _blueAccent = Color(0xFF0A84FF);
  static const Color _danger = Color(0xFFFF453A);

  @override
  void initState() {
    super.initState();
    _startSessionTimer();
  }

  void _startSessionTimer() {
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.sessionManager.isSessionExpired) {
        _sessionTimer?.cancel();
        _autoLogout();
      } else {
        if (mounted) setState(() {});
      }
    });
  }

  void _autoLogout() {
    widget.sessionManager.logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⏱ Sesi habis! Silakan login kembali.'),
        backgroundColor: Colors.orange,
      ),
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _manualLogout() {
    _sessionTimer?.cancel();
    widget.sessionManager.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  String get _sessionTimeDisplay {
    final secs = widget.sessionManager.sessionRemainingSeconds;
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _sessionTimerColor {
    final secs = widget.sessionManager.sessionRemainingSeconds;
    if (secs < 60) return _danger;
    if (secs < 120) return Colors.orange;
    return _blueAccent;
  }

  @override
  Widget build(BuildContext context) {
    final user = WalletService.activeUser;
    final transactions = widget.walletService.transactions;

    return GestureDetector(
      onTap: widget.sessionManager.refreshSession,
      child: Scaffold(
        backgroundColor: _bg,
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 100), // Ruang untuk floating nav
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(user),
                    _buildBalanceCard(user),
                    _buildQuickActions(),
                    _buildTransactionList(transactions),
                  ],
                ),
              ),
            ),
            // Floating Bottom Navigation
            Align(
              alignment: Alignment.bottomCenter,
              child: _buildFloatingBottomNav(),
            ),
          ],
        ),
      ),
    );
  }

  // ── 1. HEADER ────────────────────────────────
  Widget _buildHeader(UserModel user) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Profil & Session Timer menyatu di kiri
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.blue.shade100,
                child: Text(
                  user.name[0],
                  style: const TextStyle(
                      color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 20),
                ),
              ),
              const SizedBox(width: 12),
              // Session Timer sebagai indikator keamanan aktif
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _sessionTimerColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_rounded, color: _sessionTimerColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      _sessionTimeDisplay,
                      style: TextStyle(
                        color: _sessionTimerColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Ikon Aksi Kanan (Headphone & Logout)
          Row(
            children: [
              _buildTopIconBtn(Icons.headset_mic_rounded, () {}),
              const SizedBox(width: 12),
              Stack(
                children: [
                  _buildTopIconBtn(Icons.logout_rounded, _manualLogout),
                  const Positioned(
                    right: 0,
                    top: 0,
                    child: SizedBox(
                      width: 10,
                      height: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopIconBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(
          color: _white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: _textDark, size: 22),
      ),
    );
  }

  // ── 2. CARD UI (Gaya Credit Card) ──────────────
  Widget _buildBalanceCard(UserModel user) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1A2E).withValues(alpha:0.4),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Lingkaran dekoratif kanan atas
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -40,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TOTAL BALANCE',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _balanceVisible = !_balanceVisible),
                      child: Icon(
                        _balanceVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white38,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _balanceVisible
                      ? _currencyFormat.format(user.balance)
                      : 'Rp ••••••••',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${user.phone.substring(0, 4)} • ${user.phone.substring(4, 8)} • ${user.phone.substring(8)}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      user.name.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. QUICK ACTIONS (Rounded Buttons) ─────────
  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildActionBtn(Icons.credit_card_rounded, 'Transfer', () async {
            widget.sessionManager.refreshSession();
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TransferScreen(
                  walletService: widget.walletService,
                  sessionManager: widget.sessionManager,
                ),
              ),
            );
            if (result == true && mounted) setState(() {});
          }),
          _buildActionBtn(Icons.account_balance_wallet_rounded, 'Top Up', () {
            widget.sessionManager.refreshSession();
            _showTopUpDialog();
          }),
          _buildActionBtn(Icons.more_horiz_rounded, 'More', () {
            widget.sessionManager.refreshSession();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SecuritySettingsScreen(
                  sessionManager: widget.sessionManager,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: _textDark, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(color: _textGrey, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 4. PAYMENT HISTORY ─────────────────────────
  Widget _buildTransactionList(List<TransactionModel> transactions) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment History',
            style: TextStyle(color: _textDark, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...transactions.map((trx) => _buildTransactionTile(trx)),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(TransactionModel trx) {
    final isDebit = trx.isDebit;
    final amountText = '${isDebit ? "-" : ""}${_currencyFormat.format(trx.amount)}';

    final iconData = _getTransactionIcon(trx.type);
    final dateStr = DateFormat('d MMMM, yyyy').format(trx.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Kotak Ikon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: _textDark, size: 24),
                ),
                const SizedBox(width: 16),
                // Teks Deskripsi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trx.description,
                        style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Transaksi Aman', // Dummy teks tambahan
                        style: TextStyle(color: _textGrey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // Nominal & Tanggal
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amountText,
                      style: const TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateStr,
                      style: const TextStyle(color: _textGrey, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Pembatas (Divider) dan Status
          const Divider(color: _bg, thickness: 1.5, height: 0),
          const Padding( 
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12), 
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_offer_rounded, color: _textGrey, size: 14),
                    SizedBox(width: 6), 
                    Text( 
                      'AES-256 Encrypted', 
                      style: TextStyle(color: _textGrey, fontSize: 12),
                    ),
                  ],
                ),
                Text(
                  'Paid Successfully',
                  style: TextStyle(color: _blueAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getTransactionIcon(TransactionType type) {
    switch (type) {
      case TransactionType.transfer:
        return Icons.compare_arrows_rounded;
      case TransactionType.topup:
        return Icons.add_card_rounded;
      case TransactionType.payment:
        return Icons.shopping_bag_rounded;
    }
  }

  // ── 5. FLOATING BOTTOM NAVIGATION ──────────────
  Widget _buildFloatingBottomNav() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24, left: 60, right: 60),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: _cardBg, // Kapsul gelap
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavIcon(Icons.home_filled, 'Home', 0),
          _buildNavIcon(Icons.account_balance_wallet_rounded, '', 1),
          _buildNavIcon(Icons.bar_chart_rounded, '', 2),
          _buildNavIcon(Icons.person_rounded, '', 3),
        ],
      ),
    );
  }

  Widget _buildNavIcon(IconData icon, String label, int index) {
    final isSelected = _selectedNav == index;
    return GestureDetector(
      onTap: () {
        if (index == 3) {
          // Index 3 = ikon person → Pengaturan Keamanan
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SecuritySettingsScreen(
                sessionManager: widget.sessionManager,
              ),
            ),
          );
          return;
        }
        setState(() => _selectedNav = index);
      },
      child: Container(
        padding: isSelected ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8) : const EdgeInsets.all(8),
        decoration: isSelected
            ? BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20))
            : null,
        child: Row(
          children: [
            Icon(icon, color: isSelected ? _white : Colors.white54, size: 24),
            if (isSelected && label.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: _white, fontSize: 14, fontWeight: FontWeight.bold)),
            ]
          ],
        ),
      ),
    );
  }

  // ── Top Up Dialog ─────────────────────────────
  void _showTopUpDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Top Up Saldo', style: TextStyle(color: _textDark, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: _textDark),
          decoration: InputDecoration(
            hintText: 'Jumlah (Rp)',
            hintStyle: const TextStyle(color: _textGrey),
            prefixText: 'Rp ',
            prefixStyle: const TextStyle(color: _blueAccent),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _blueAccent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: _textGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              final val = controller.text;
              if (val.isNotEmpty && double.tryParse(val) != null && double.parse(val) > 0) {
                widget.walletService.topUp(double.parse(val));
                Navigator.pop(context);
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _blueAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Top Up', style: TextStyle(color: _white)),
          ),
        ],
      ),
    );
  }
}