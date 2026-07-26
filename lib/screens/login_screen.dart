// lib/screens/login_screen.dart
// ============================================================
// SCREEN 1: LOGIN / AUTENTIKASI PIN - Redesigned (Light Mode)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';
import '../services/session_manager.dart';
import '../services/wallet_service.dart';
import '../services/storage_service.dart'; // Untuk mengecek memori
import 'dashboard_screen.dart';
import 'register_screen.dart'; // Untuk tombol daftar
import 'dart:async';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _pinController = TextEditingController();
  final _sessionManager = SessionManager();
  final _walletService = WalletService();
  final _focusNode = FocusNode();

  bool _isPinVisible = false;
  String _errorMessage = '';
  bool _isLoading = false;
  Timer? _lockTimer;
  
  // State untuk mengecek ketersediaan akun
  bool _hasAccount = false;
  bool _isCheckingAccount = true;

  // Warna tema
  static const Color _bg      = Color(0xFFF5F6FA);
  static const Color _accent  = Color(0xFF2563EB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF9098B1);
  static const Color _white   = Colors.white;

  // Animasi shake
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _checkAccount(); // Cek akun begitu aplikasi dibuka
    
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  // Fungsi mengecek akun di Secure Storage
  Future<void> _checkAccount() async {
    final user = await StorageService.loadUser();
    if (user != null) {
      WalletService.setActiveUser(user);
    }
    if (mounted) {
      setState(() {
        _hasAccount = user != null;
        _isCheckingAccount = false;
      });
    }
  }

  void _startLockTimer() {
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_sessionManager.isLocked) {
          _errorMessage = 'Terlalu banyak percobaan. Tunggu ${_sessionManager.lockRemainingTime}';
        } else {
          _errorMessage = '';
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    _shakeController.dispose();
    _focusNode.dispose();
    _lockTimer?.cancel();
    super.dispose();
  }

  // PROSES LOGIN
  void _processLogin() async {
    _sessionManager.resetLock();
    if (_sessionManager.isLocked) {
      setState(() {
        _errorMessage = 'Akun terkunci. Tunggu ${_sessionManager.lockRemainingTime}';
      });
      return;
    }

    final pin = _pinController.text.trim();
    if (!SecurityService.isValidPin(pin)) {
      setState(() => _errorMessage = 'PIN tidak valid.');
      _shakeController.forward(from: 0);
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));

    final isValid = SecurityService.verifyPin(pin, WalletService.activeUser.pinHash);

    if (isValid) {
      await _sessionManager.onLoginSuccess(
        WalletService.activeUser.id,
        WalletService.activeUser.pinHash,
      );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              sessionManager: _sessionManager,
              walletService: _walletService,
            ),
          ),
        );
      }
    } else {
      await _sessionManager.onLoginFailure();
      _pinController.clear();
      _shakeController.forward(from: 0);
      
      setState(() => _isLoading = false);

      if (_sessionManager.isLocked) {
        _startLockTimer(); 
      } else {
        final remaining = SecurityService.maxLoginAttempts - _sessionManager.loginAttempts;
        setState(() {
          _errorMessage = 'PIN salah. Sisa percobaan: $remaining';
        });
      }
    }
  }

  Widget _buildPinDots() {
    const totalDots = 6;
    final filledCount = _pinController.text.length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: List.generate(totalDots, (i) {
        final filled = i < filledCount;
        return Container(
          margin: const EdgeInsets.only(right: 10),
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? _accent : Colors.grey.shade300,
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: GestureDetector(
        onTap: () {
          if (_hasAccount) _focusNode.requestFocus();
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 52),

                // ── Logo ─────────────────────────────────
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withValues(alpha:0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: _accent,
                    size: 36,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Nama App ──────────────────────────────
                const Text(
                  'DompetKu',
                  style: TextStyle(
                    color: _textDark,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Smart Security for Smart Payments',
                  style: TextStyle(
                    color: _textGrey,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 32),

                // ── Info Keamanan ─────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha:0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shield_rounded,
                          color: _accent.withValues(alpha:0.7), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Data dienkripsi dengan standar bank. Max ${SecurityService.maxLoginAttempts}x percobaan login.',
                          style: TextStyle(
                            color: _accent.withValues(alpha:0.85),
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ── LOGIKA TAMPILAN DINAMIS ──────────────────
                if (_isCheckingAccount)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: CircularProgressIndicator(color: _accent),
                  )
                else if (!_hasAccount)
                  // TAMPILAN 1: BELUM ADA AKUN (MENAMPILKAN TOMBOL DAFTAR)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(20),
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
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_add_rounded, size: 42, color: _accent),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Belum Punya Akun?',
                          style: TextStyle(color: _textDark, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Daftar sekarang untuk mulai menggunakan DompetKu secara aman.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _textGrey, fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () async {
                              // Arahkan ke halaman pendaftaran
                              final success = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const RegisterScreen()),
                              );
                              // Jika sukses mendaftar, cek ulang akun
                              if (success == true) {
                                _checkAccount(); 
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _accent,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text(
                              'Daftar Sekarang', 
                              style: TextStyle(color: _white, fontSize: 15, fontWeight: FontWeight.bold)
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // TAMPILAN 2: SUDAH ADA AKUN (INPUT PIN)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'MASUKKAN PIN',
                      style: TextStyle(
                        color: _textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        _shakeAnimation.value *
                            (_shakeController.status == AnimationStatus.forward
                                ? -1
                                : 1),
                        0,
                      ),
                      child: child,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha:0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          TextField(
                            controller: _pinController,
                            focusNode: _focusNode,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            obscureText: !_isPinVisible,
                            enabled: !_sessionManager.isLocked,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _processLogin(),
                            style: const TextStyle(
                              color: Colors.transparent,
                              fontSize: 1,
                            ),
                            cursorColor: Colors.transparent,
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: Colors.transparent,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 56, vertical: 18),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(left: 16),
                            child: Icon(Icons.lock_outline_rounded,
                                color: _textGrey, size: 20),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 52),
                            child: _isPinVisible
                                ? Text(
                                    _pinController.text.isEmpty
                                        ? '••••'
                                        : _pinController.text,
                                    style: const TextStyle(
                                      color: _textDark,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 4,
                                    ),
                                  )
                                : _buildPinDots(),
                          ),
                          Positioned(
                            right: 4,
                            child: IconButton(
                              icon: Icon(
                                _isPinVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: _textGrey,
                                size: 20,
                              ),
                              onPressed: () =>
                                  setState(() => _isPinVisible = !_isPinVisible),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (_sessionManager.loginAttempts > 0 &&
                      !_sessionManager.isLocked)
                    Row(
                      children: List.generate(
                        SecurityService.maxLoginAttempts,
                        (i) => Container(
                          margin: const EdgeInsets.only(right: 6),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _sessionManager.loginAttempts
                                ? Colors.red
                                : Colors.grey.shade300,
                          ),
                        ),
                      ),
                    ),

                  if (_errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(
                              color: Colors.redAccent, fontSize: 12.5),
                        ),
                      ),
                    ),

                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: (_isLoading || _sessionManager.isLocked)
                          ? null
                          : _processLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        disabledBackgroundColor: Colors.grey.shade300,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: _white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Masuk',
                              style: TextStyle(
                                color: _white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // ── Footer ────────────────────────────────
                Text(
                  '@DompetKu • UI/UX Security Demo',
                  style: TextStyle(
                    color: _textGrey.withValues(alpha:0.6),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}