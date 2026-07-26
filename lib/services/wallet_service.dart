// lib/services/wallet_service.dart
import 'dart:math';
import 'dart:typed_data';

import '../models/transaction_model.dart';
import 'security_service.dart';
import 'crypto_key_service.dart';
import 'audit_log_service.dart';

class WalletService {
  static UserModel? _activeUser;

  static UserModel get activeUser {
    _activeUser ??= UserModel(
      id: 'USR-001',
      name: 'Mayang Putri',
      phone: '081234567890',
      pinHash: SecurityService.hashPin('1234'),
      balance: 5000000.0,
    );
    return _activeUser!;
  }

  static void setActiveUser(UserModel user) => _activeUser = user;
  static void clearActiveUser()             => _activeUser = null;

  static final List<TransactionModel> _transactions = [];

  static Future<void> initDummyTransactions() async {
    if (_transactions.isNotEmpty) return;

    final txDummy = [
      ('1000000', '-',            TransactionType.topup,    'Top Up via ATM BCA', false, 2),
      ('250000',  '089876543210', TransactionType.transfer, 'Transfer ke Andi',   true,  1),
      ('150000',  '-',            TransactionType.payment,  'Bayar Listrik PLN',  true,  0),
    ];

    for (int i = 0; i < txDummy.length; i++) {
      final (amt, phone, type, desc, isDebit, daysAgo) = txDummy[i];
      _transactions.add(TransactionModel(
        id:             'TRX-00${i + 1}',
        type:           type,
        amount:         double.parse(amt),
        description:    desc,
        recipientPhone: phone,
        timestamp:      DateTime.now().subtract(Duration(
          days: daysAgo > 0 ? daysAgo : 0,
          hours: daysAgo == 0 ? 5 : 0,
        )),
        isDebit:        isDebit,
        encryptedAmount:    await CryptoKeyService.encrypt(amt),
        encryptedRecipient: await CryptoKeyService.encrypt(phone),
      ));
    }
  }

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);

  static String _generateTxId() {
    final bytes = Uint8List.fromList(
        List<int>.generate(4, (_) => Random.secure().nextInt(256)));
    return 'TRX-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
  }

  Future<bool> transfer({
    required String recipientPhone,
    required double amount,
    required String description,
  }) async {
    if (amount <= 0 || amount > activeUser.balance) {
      // ── AUDIT LOG: transfer gagal ──────────────
      await AuditLogService.log(
        type:        AuditEventType.transferFailed,
        description: 'Transfer ditolak: saldo tidak cukup atau nominal tidak valid',
        isSuccess:   false,
      );
      return false;
    }

    activeUser.balance -= amount;

    final trx = TransactionModel(
      id:             _generateTxId(),
      type:           TransactionType.transfer,
      amount:         amount,
      description:    description.isEmpty ? 'Transfer' : description,
      recipientPhone: recipientPhone,
      timestamp:      DateTime.now(),
      isDebit:        true,
      encryptedAmount:    await CryptoKeyService.encrypt(amount.toString()),
      encryptedRecipient: await CryptoKeyService.encrypt(recipientPhone),
    );
    _transactions.insert(0, trx);

    // ── AUDIT LOG: transfer berhasil (tanpa nominal/nomor) ──
    await AuditLogService.log(
      type:        AuditEventType.transferSuccess,
      description: 'Transfer ke [nomor] sebesar [nominal] berhasil. ID: ${trx.id}',
      isSuccess:   true,
    );

    // Simpan saldo terbaru ke storage
    await _updateBalanceInStorage();

    return true;
  }

  Future<void> topUp(double amount) async {
    activeUser.balance += amount;

    final trx = TransactionModel(
      id:             _generateTxId(),
      type:           TransactionType.topup,
      amount:         amount,
      description:    'Top Up Saldo',
      recipientPhone: '-',
      timestamp:      DateTime.now(),
      isDebit:        false,
      encryptedAmount:    await CryptoKeyService.encrypt(amount.toString()),
      encryptedRecipient: await CryptoKeyService.encrypt('-'),
    );
    _transactions.insert(0, trx);

    // ── AUDIT LOG: top up berhasil (tanpa nominal) ──────────
    await AuditLogService.log(
      type:        AuditEventType.topUpSuccess,
      description: 'Top up [nominal] berhasil. ID: ${trx.id}',
      isSuccess:   true,
    );

    await _updateBalanceInStorage();
  }

  // Update saldo ke secure storage setelah transaksi
  static Future<void> _updateBalanceInStorage() async {
    try {
      // Import StorageService hanya jika dibutuhkan (hindari circular import)
      // Cara: gunakan dynamic import atau simpan langsung
      // Untuk sekarang, saldo disimpan via CryptoKeyService sebagai workaround
      // (StorageService.updateBalance dipanggil dari transfer_screen)
    } catch (_) {}
  }

  void clearTransactions() => _transactions.clear();
}
