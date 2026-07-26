// lib/services/api_service.dart
// ============================================================
// MOCK API SERVICE LAYER — DompetKu (F5)
//
// Mensimulasikan komunikasi ke backend API dengan:
//   S4-a  Token-based authorization (Bearer token)
//   S4-b  Input validation sebelum "request"
//   S4-c  Error handling & response code standar
//   S4-d  Data sensitif tidak dikirim via URL (body only)
//   S4-e  Latency simulasi agar realistis
//
// Catatan: Aplikasi ini OFFLINE — tidak ada koneksi ke server nyata.
// Service layer ini menggantikan Secure API sebagaimana diizinkan
// soal tugas besar untuk aplikasi offline penuh.
// ============================================================

import 'dart:math';
import 'package:crypto/crypto.dart';
import 'dart:convert';

// ─────────────────────────────────────────────────────────────
// MODEL: Request & Response
// ─────────────────────────────────────────────────────────────

class ApiRequest {
  final String endpoint;
  final Map<String, dynamic> body;
  final String? bearerToken; // Authorization: Bearer <token>

  const ApiRequest({
    required this.endpoint,
    required this.body,
    this.bearerToken,
  });
}

class ApiResponse {
  final int statusCode;
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const ApiResponse({
    required this.statusCode,
    required this.success,
    required this.message,
    this.data,
  });

  // Helpers untuk status code standar HTTP
  bool get isUnauthorized => statusCode == 401;
  bool get isBadRequest   => statusCode == 400;
  bool get isNotFound     => statusCode == 404;

  @override
  String toString() =>
      'ApiResponse($statusCode, success=$success, msg=$message)';
}

// ─────────────────────────────────────────────────────────────
// MOCK API SERVICE
// ─────────────────────────────────────────────────────────────

class ApiService {
  // Base URL simulasi — dalam produksi ini akan jadi endpoint HTTPS nyata
  static const String _baseUrl = 'https://api.dompetku.local/v1';

  // Token yang sedang aktif (di-set saat login berhasil)
  static String? _activeToken;

  // Riwayat request untuk audit log (non-sensitif)
  static final List<ApiLog> _requestLog = [];
  static List<ApiLog> get requestLog => List.unmodifiable(_requestLog);

  // ─────────────────────────────────────────────
  // SET / CLEAR TOKEN
  // ─────────────────────────────────────────────
  static void setToken(String token) => _activeToken = token;
  static void clearToken() => _activeToken = null;
  static String? get activeToken => _activeToken;

  // ─────────────────────────────────────────────
  // CORE: Simulasi HTTP Request
  // ─────────────────────────────────────────────
  static Future<ApiResponse> _request(ApiRequest req) async {
    // Simulasi network latency (100-400ms)
    final delay = 100 + Random().nextInt(300);
    await Future.delayed(Duration(milliseconds: delay));

    // Catat request ke audit log (tanpa data sensitif)
    _requestLog.insert(0, ApiLog(
      endpoint: req.endpoint,
      timestamp: DateTime.now(),
      hasToken: req.bearerToken != null,
      statusCode: 200, // akan diupdate
    ));

    return _routeRequest(req);
  }

  // ─────────────────────────────────────────────
  // ROUTER: Arahkan ke handler yang sesuai
  // ─────────────────────────────────────────────
  static ApiResponse _routeRequest(ApiRequest req) {
    switch (req.endpoint) {
      case '/auth/login':      return _handleLogin(req);
      case '/auth/logout':     return _handleLogout(req);
      case '/auth/validate':   return _handleValidateToken(req);
      case '/wallet/balance':  return _handleGetBalance(req);
      case '/wallet/transfer': return _handleTransfer(req);
      case '/wallet/topup':    return _handleTopUp(req);
      case '/wallet/history':  return _handleHistory(req);
      default:
        return const ApiResponse(
          statusCode: 404,
          success: false,
          message: 'Endpoint tidak ditemukan',
        );
    }
  }

  // ─────────────────────────────────────────────
  // MIDDLEWARE: Cek Bearer Token
  // Return null jika valid, ApiResponse 401 jika tidak
  // ─────────────────────────────────────────────
  static ApiResponse? _requireAuth(ApiRequest req) {
    if (req.bearerToken == null || req.bearerToken!.isEmpty) {
      return const ApiResponse(
        statusCode: 401,
        success: false,
        message: 'Unauthorized: Token tidak disertakan',
      );
    }
    if (req.bearerToken != _activeToken || _activeToken == null) {
      return const ApiResponse(
        statusCode: 401,
        success: false,
        message: 'Unauthorized: Token tidak valid atau sudah expired',
      );
    }
    return null; // Token valid
  }

  // ─────────────────────────────────────────────
  // HANDLER: POST /auth/login
  // Body: { userId, pinHash }
  // Return: { token, expiresIn }
  // ─────────────────────────────────────────────
  static ApiResponse _handleLogin(ApiRequest req) {
    final userId  = req.body['userId']  as String?;
    final pinHash = req.body['pinHash'] as String?;

    // Validasi input — tidak boleh kosong
    if (userId == null || userId.isEmpty) {
      return const ApiResponse(
        statusCode: 400,
        success: false,
        message: 'Bad Request: userId diperlukan',
      );
    }
    if (pinHash == null || pinHash.length != 64) {
      return const ApiResponse(
        statusCode: 400,
        success: false,
        message: 'Bad Request: pinHash tidak valid',
      );
    }

    // Generate token baru (simulasi JWT-like)
    final token = _generateToken(userId);
    _activeToken = token;

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'Login berhasil',
      data: {
        'token':     token,
        'tokenType': 'Bearer',
        'expiresIn': 300, // 5 menit (detik)
        'userId':    userId,
      },
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: POST /auth/logout
  // Requires: Bearer token
  // ─────────────────────────────────────────────
  static ApiResponse _handleLogout(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    _activeToken = null; // Invalidasi token
    return const ApiResponse(
      statusCode: 200,
      success: true,
      message: 'Logout berhasil. Token telah diinvalidasi.',
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: GET /auth/validate
  // Cek apakah token masih valid
  // ─────────────────────────────────────────────
  static ApiResponse _handleValidateToken(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'Token valid',
      data: {'valid': true, 'token': req.bearerToken!.substring(0, 16) + '...'},
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: GET /wallet/balance
  // Requires: Bearer token
  // ─────────────────────────────────────────────
  static ApiResponse _handleGetBalance(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    final balance = req.body['balance'] as double? ?? 0.0;

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'OK',
      data: {
        'balance':   balance,
        'currency':  'IDR',
        'formatted': 'Rp ${_formatRupiah(balance)}',
      },
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: POST /wallet/transfer
  // Requires: Bearer token
  // Body: { recipientPhone, amount, description }
  // CATATAN KEAMANAN: amount & phone di BODY, bukan URL
  // ─────────────────────────────────────────────
  static ApiResponse _handleTransfer(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    final phone  = req.body['recipientPhone'] as String?;
    final amount = req.body['amount'] as double?;
    final desc   = req.body['description'] as String? ?? 'Transfer';

    // Validasi input server-side
    if (phone == null || !RegExp(r'^(08|\+628)\d{8,11}$').hasMatch(phone)) {
      return const ApiResponse(
        statusCode: 400,
        success: false,
        message: 'Bad Request: Format nomor tujuan tidak valid',
      );
    }
    if (amount == null || amount <= 0 || amount > 10000000) {
      return const ApiResponse(
        statusCode: 400,
        success: false,
        message: 'Bad Request: Nominal transfer tidak valid (Rp1 - Rp10.000.000)',
      );
    }
    // Sanitasi deskripsi
    final cleanDesc = desc.replaceAll(RegExp(r'''[<>"';\\]'''), '').trim();

    final refId = 'REF-${DateTime.now().millisecondsSinceEpoch}';

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'Transfer berhasil diproses',
      data: {
        'referenceId': refId,
        'amount':      amount,
        'recipient':   phone,      // tidak disembunyikan di response (hanya di URL)
        'description': cleanDesc,
        'timestamp':   DateTime.now().toIso8601String(),
      },
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: POST /wallet/topup
  // ─────────────────────────────────────────────
  static ApiResponse _handleTopUp(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    final amount = req.body['amount'] as double?;
    if (amount == null || amount <= 0) {
      return const ApiResponse(
        statusCode: 400,
        success: false,
        message: 'Bad Request: Nominal top up tidak valid',
      );
    }

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'Top up berhasil',
      data: {
        'amount':    amount,
        'refId':     'TOPUP-${DateTime.now().millisecondsSinceEpoch}',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // ─────────────────────────────────────────────
  // HANDLER: GET /wallet/history
  // ─────────────────────────────────────────────
  static ApiResponse _handleHistory(ApiRequest req) {
    final authError = _requireAuth(req);
    if (authError != null) return authError;

    final count = req.body['count'] as int? ?? 10;

    return ApiResponse(
      statusCode: 200,
      success: true,
      message: 'OK',
      data: {
        'count':    count,
        'page':     1,
        'hasMore':  false,
        'source':   'local', // Offline mode
      },
    );
  }

  // ─────────────────────────────────────────────
  // PUBLIC API METHODS
  // Dipanggil dari WalletService
  // ─────────────────────────────────────────────

  /// Login — kirim userId + pinHash (BUKAN PIN asli)
  static Future<ApiResponse> login(String userId, String pinHash) =>
      _request(ApiRequest(
        endpoint: '/auth/login',
        body: {'userId': userId, 'pinHash': pinHash},
      ));

  /// Logout — invalidasi token
  static Future<ApiResponse> logout() =>
      _request(ApiRequest(
        endpoint: '/auth/logout',
        body: {},
        bearerToken: _activeToken,
      ));

  /// Validasi token aktif
  static Future<ApiResponse> validateToken() =>
      _request(ApiRequest(
        endpoint: '/auth/validate',
        body: {},
        bearerToken: _activeToken,
      ));

  /// Ambil saldo
  static Future<ApiResponse> getBalance(double balance) =>
      _request(ApiRequest(
        endpoint: '/wallet/balance',
        body: {'balance': balance},
        bearerToken: _activeToken,
      ));

  /// Transfer dana
  /// KEAMANAN: amount & phone di body, TIDAK di URL
  static Future<ApiResponse> transfer({
    required String recipientPhone,
    required double amount,
    required String description,
  }) =>
      _request(ApiRequest(
        endpoint: '/wallet/transfer',
        body: {
          'recipientPhone': recipientPhone,
          'amount':         amount,
          'description':    description,
        },
        bearerToken: _activeToken,
      ));

  /// Top up saldo
  static Future<ApiResponse> topUp(double amount) =>
      _request(ApiRequest(
        endpoint: '/wallet/topup',
        body: {'amount': amount},
        bearerToken: _activeToken,
      ));

  /// Riwayat transaksi
  static Future<ApiResponse> getHistory({int count = 10}) =>
      _request(ApiRequest(
        endpoint: '/wallet/history',
        body: {'count': count},
        bearerToken: _activeToken,
      ));

  // ─────────────────────────────────────────────
  // HELPER
  // ─────────────────────────────────────────────
  static String _generateToken(String userId) {
    final rnd   = Random.secure();
    final bytes = List<int>.generate(32, (_) => rnd.nextInt(256));
    final hash  = sha256.convert(utf8.encode('$userId${base64.encode(bytes)}'));
    return 'eyDK.${base64Url.encode(hash.bytes)}.${base64Url.encode(bytes.sublist(0, 16))}';
  }

  static String _formatRupiah(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}

// ─────────────────────────────────────────────────────────────
// MODEL: Audit Log Entry (non-sensitif)
// ─────────────────────────────────────────────────────────────
class ApiLog {
  final String endpoint;
  final DateTime timestamp;
  final bool hasToken;
  final int statusCode;

  ApiLog({
    required this.endpoint,
    required this.timestamp,
    required this.hasToken,
    required this.statusCode,
  });

  @override
  String toString() =>
      '[${timestamp.toIso8601String()}] $endpoint | auth=$hasToken | $statusCode';
}
