import 'dart:math';
import '../models/transaction_model.dart';
import 'security_service.dart';

class WalletService {
  // PIN dummy: 1234 → disimpan sebagai hash SHA-256
  static final UserModel dummyUser = UserModel(
    id: 'USR-001',
    name: 'Mayang Putri',
    phone: '081234567890',
    pinHash: SecurityService.hashPin('1234'), // Hash dari PIN '1234'
    balance: 5000000.0,
  );

  // RIWAYAT TRANSAKSI DUMMY (data simulasi)
  static final List<TransactionModel> _transactions = [
    TransactionModel(
      id: 'TRX-001',
      type: TransactionType.topup,
      amount: 1000000,
      description: 'Top Up via ATM BCA',
      recipientPhone: '-',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      isDebit: false,
      encryptedAmount: SecurityService.encryptData('1000000', 'EWALLET_KEY'),
      encryptedRecipient: SecurityService.encryptData('-', 'EWALLET_KEY'),
    ),
    TransactionModel(
      id: 'TRX-002',
      type: TransactionType.transfer,
      amount: 250000,
      description: 'Transfer ke Andi',
      recipientPhone: '089876543210',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      isDebit: true,
      encryptedAmount: SecurityService.encryptData('250000', 'EWALLET_KEY'),
      encryptedRecipient: SecurityService.encryptData('089876543210', 'EWALLET_KEY'),
    ),
    TransactionModel(
      id: 'TRX-003',
      type: TransactionType.payment,
      amount: 150000,
      description: 'Bayar Listrik PLN',
      recipientPhone: '-',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      isDebit: true,
      encryptedAmount: SecurityService.encryptData('150000', 'EWALLET_KEY'),
      encryptedRecipient: SecurityService.encryptData('-', 'EWALLET_KEY'),
    ),
  ];

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  // PROSES TRANSFER
  bool transfer({
    required String recipientPhone,
    required double amount,
    required String description,
  }) {
    if (amount > dummyUser.balance) return false;
    if (amount <= 0) return false;

    // Kurangi saldo
    dummyUser.balance -= amount;

    // Simpan transaksi (dengan enkripsi data sensitif)
    final trx = TransactionModel(
      id: 'TRX-${Random().nextInt(9999).toString().padLeft(4, '0')}',
      type: TransactionType.transfer,
      amount: amount,
      description: description.isEmpty ? 'Transfer' : description,
      recipientPhone: recipientPhone,
      timestamp: DateTime.now(),
      isDebit: true,
      // Data sensitif dienkripsi sebelum disimpan
      encryptedAmount: SecurityService.encryptData(amount.toString(), 'EWALLET_KEY'),
      encryptedRecipient: SecurityService.encryptData(recipientPhone, 'EWALLET_KEY'),
    );
    _transactions.insert(0, trx);
    return true;
  }

  // TOP UP SALDO

  void topUp(double amount) {
    dummyUser.balance += amount;
    final trx = TransactionModel(
      id: 'TRX-${Random().nextInt(9999).toString().padLeft(4, '0')}',
      type: TransactionType.topup,
      amount: amount,
      description: 'Top Up Saldo',
      recipientPhone: '-',
      timestamp: DateTime.now(),
      isDebit: false,
      encryptedAmount: SecurityService.encryptData(amount.toString(), 'EWALLET_KEY'),
      encryptedRecipient: SecurityService.encryptData('-', 'EWALLET_KEY'),
    );
    _transactions.insert(0, trx);
  }
}
