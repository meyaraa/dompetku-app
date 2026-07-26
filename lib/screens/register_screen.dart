import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';
import '../services/storage_service.dart';
import '../services/wallet_service.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController    = TextEditingController();
  final _phoneController   = TextEditingController();
  final _pinController     = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isPinVisible     = false;
  bool _isConfirmVisible = false;
  bool _isLoading        = false;

  String _nameError    = '';
  String _phoneError   = '';
  String _pinError     = '';
  String _confirmError = '';

  // Kekuatan PIN
  int _pinStrength = 0; // 0=lemah, 1=sedang, 2=kuat

  // ── Warna tema ────────────────────────────────
  static const Color _bg       = Color(0xFFF5F6FA);
  static const Color _accent   = Color(0xFF2563EB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF9098B1);
  static const Color _white    = Colors.white;
  static const Color _success  = Color(0xFF2ECC71);
  static const Color _danger   = Color(0xFFE74C3C);

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // CEK KEKUATAN PIN
  // ─────────────────────────────────────────────
  void _checkPinStrength(String pin) {
    if (pin.length < 4) {
      setState(() => _pinStrength = 0);
      return;
    }

    // Cek PIN semua angka sama (1111, 2222, dll)
    final allSame = pin.split('').every((c) => c == pin[0]);

    // Cek PIN berurutan (1234, 2345, 0123, dll)
    bool isSequential = true;
    for (int i = 1; i < pin.length; i++) {
      if (int.parse(pin[i]) - int.parse(pin[i - 1]) != 1) {
        isSequential = false;
        break;
      }
    }

    // Cek berurutan terbalik (4321, dll)
    bool isReverseSeq = true;
    for (int i = 1; i < pin.length; i++) {
      if (int.parse(pin[i - 1]) - int.parse(pin[i]) != 1) {
        isReverseSeq = false;
        break;
      }
    }

    if (allSame || isSequential || isReverseSeq) {
      setState(() => _pinStrength = 0); // Lemah
    } else if (pin.length >= 6) {
      setState(() => _pinStrength = 2); // Kuat
    } else {
      setState(() => _pinStrength = 1); // Sedang
    }
  }

  // ─────────────────────────────────────────────
  // VALIDASI SEMUA INPUT
  // ─────────────────────────────────────────────
  bool _validate() {
    bool valid = true;

    // Nama
    if (!SecurityService.isValidName(_nameController.text)) {
      setState(() => _nameError = 'Nama harus 2-50 karakter, hanya huruf');
      valid = false;
    } else {
      setState(() => _nameError = '');
    }

    // Nomor HP
    if (!SecurityService.isValidPhoneNumber(_phoneController.text.trim())) {
      setState(() => _phoneError = 'Format: 08xx atau +628xx');
      valid = false;
    } else {
      setState(() => _phoneError = '');
    }

    // PIN
    final pin = _pinController.text;
    if (!SecurityService.isValidPin(pin)) {
      setState(() => _pinError = 'PIN harus 4-6 digit angka');
      valid = false;
    } else if (_pinStrength == 0) {
      setState(() => _pinError = 'PIN terlalu mudah ditebak (hindari 1234, 1111, dll)');
      valid = false;
    } else {
      setState(() => _pinError = '');
    }

    // Konfirmasi PIN
    if (_confirmController.text != pin) {
      setState(() => _confirmError = 'PIN konfirmasi tidak cocok');
      valid = false;
    } else {
      setState(() => _confirmError = '');
    }

    return valid;
  }

  // ─────────────────────────────────────────────
  // PROSES REGISTRASI
  // ─────────────────────────────────────────────
  Future<void> _processRegister() async {
    if (!_validate()) return;

    setState(() => _isLoading = true);

    try {
      final name  = SecurityService.sanitizeInput(_nameController.text);
      final phone = _phoneController.text.trim();
      final pin   = _pinController.text;

      // Simpan ke Android Keystore via StorageService
      await StorageService.saveRegistration(
        name:           name,
        phone:          phone,
        pin:            pin,
        initialBalance: 500000.0, // Saldo awal Rp500.000
      );

      // Load user yang baru didaftarkan
      final user = await StorageService.loadUser();
      if (user != null) {
        WalletService.setActiveUser(user);
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registrasi gagal: ${e.toString()}'),
            backgroundColor: _danger,
          ),
        );
      }
    }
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
          'Buat Akun Baru',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_rounded,
                      color: _accent.withValues(alpha: 0.8), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Data disimpan terenkripsi di perangkat menggunakan Android Keystore. PIN hanya disimpan sebagai SHA-256 hash.',
                      style: TextStyle(
                        color: _accent.withValues(alpha: 0.9),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Nama ──────────────────────────────────
            _buildLabel('NAMA LENGKAP'),
            _buildTextField(
              controller: _nameController,
              hint: 'Contoh: Mayang Putri',
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              error: _nameError,
              onChanged: (_) {
                if (_nameError.isNotEmpty) setState(() => _nameError = '');
              },
            ),
            const SizedBox(height: 16),

            // ── Nomor HP ──────────────────────────────
            _buildLabel('NOMOR HP'),
            _buildTextField(
              controller: _phoneController,
              hint: '08xx atau +628xx',
              icon: Icons.smartphone_rounded,
              keyboardType: TextInputType.phone,
              error: _phoneError,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))],
              onChanged: (_) {
                if (_phoneError.isNotEmpty) setState(() => _phoneError = '');
              },
            ),
            const SizedBox(height: 16),

            // ── PIN ───────────────────────────────────
            _buildLabel('BUAT PIN (4-6 digit)'),
            _buildTextField(
              controller: _pinController,
              hint: '••••••',
              icon: Icons.lock_outline_rounded,
              keyboardType: TextInputType.number,
              obscure: !_isPinVisible,
              maxLength: 6,
              error: _pinError,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              suffixIcon: IconButton(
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
              onChanged: (val) {
                _checkPinStrength(val);
                if (_pinError.isNotEmpty) setState(() => _pinError = '');
              },
            ),

            // Indikator kekuatan PIN
            if (_pinController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildPinStrengthIndicator(),
            ],
            const SizedBox(height: 16),

            // ── Konfirmasi PIN ────────────────────────
            _buildLabel('KONFIRMASI PIN'),
            _buildTextField(
              controller: _confirmController,
              hint: '••••••',
              icon: Icons.lock_rounded,
              keyboardType: TextInputType.number,
              obscure: !_isConfirmVisible,
              maxLength: 6,
              error: _confirmError,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              suffixIcon: IconButton(
                icon: Icon(
                  _isConfirmVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textGrey,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _isConfirmVisible = !_isConfirmVisible),
              ),
              onChanged: (_) {
                if (_confirmError.isNotEmpty) setState(() => _confirmError = '');
              },
            ),
            const SizedBox(height: 28),

            // ── Info Saldo Awal ───────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _success.withValues(alpha: 0.3)),
              ),
              child: const Row(
                 children: [
                  Icon(Icons.card_giftcard_rounded,
                      color: _success, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Akun baru mendapat saldo awal Rp500.000 (data simulasi)',
                      style: TextStyle(
                        color: Color(0xFF166534),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Tombol Daftar ─────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _processRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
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
                        'Buat Akun',
                        style: TextStyle(
                          color: _white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // WIDGET HELPERS
  // ─────────────────────────────────────────────
  Widget _buildLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: _textGrey,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      );

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
    bool obscure = false,
    int? maxLength,
    String error = '',
    Widget? suffixIcon,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            maxLength: maxLength,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            style: const TextStyle(color: _textDark, fontSize: 15),
            decoration: InputDecoration(
              counterText: '',
              hintText: hint,
              hintStyle: const TextStyle(color: _textGrey, fontSize: 14),
              prefixIcon: Icon(icon, color: _textGrey, size: 20),
              suffixIcon: suffixIcon,
              filled: true,
              fillColor: Colors.transparent,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: _accent, width: 2),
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
              style: const TextStyle(
                  color: Colors.redAccent, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildPinStrengthIndicator() {
    final labels = ['Lemah', 'Sedang', 'Kuat'];
    final colors = [_danger, Colors.orange, _success];
    // final fills  = [1, 2, 3];

    return Row(
      children: [
        ...List.generate(3, (i) => Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: i <= _pinStrength
                  ? colors[_pinStrength]
                  : Colors.grey.shade200,
            ),
          ),
        )),
        const SizedBox(width: 8),
        Text(
          labels[_pinStrength],
          style: TextStyle(
            color: colors[_pinStrength],
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}