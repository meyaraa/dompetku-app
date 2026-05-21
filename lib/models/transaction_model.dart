// lib/models/transaction_model.dart
// ============================================================
// MODEL DATA APLIKASI
// User, Transaction, StorageData (plaintext vs encrypted)
// ============================================================

class UserModel {
  final String id;
  final String name;
  final String phone;
  final String pinHash;    // PIN tersimpan dalam bentuk HASH (SHA-256)
  double balance;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.pinHash,
    required this.balance,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'pinHash': pinHash,
    'balance': balance,
  };
}

// ─────────────────────────────────────────────
// MODEL TRANSAKSI
// ─────────────────────────────────────────────
enum TransactionType { transfer, topup, payment }

class TransactionModel {
  final String id;
  final TransactionType type;
  final double amount;
  final String description;
  final String recipientPhone;
  final DateTime timestamp;
  final bool isDebit;

  // Data terenkripsi (untuk demonstrasi perbedaan plaintext vs encrypted)
  final String encryptedAmount;   // Amount dalam bentuk terenkripsi
  final String encryptedRecipient; // Nomor tujuan terenkripsi

  TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.recipientPhone,
    required this.timestamp,
    required this.isDebit,
    required this.encryptedAmount,
    required this.encryptedRecipient,
  });

  String get typeLabel {
    switch (type) {
      case TransactionType.transfer: return 'Transfer';
      case TransactionType.topup: return 'Top Up';
      case TransactionType.payment: return 'Pembayaran';
    }
  }
}

// ─────────────────────────────────────────────
// DEMONSTRASI: PLAINTEXT vs ENCRYPTED STORAGE
// Untuk pengujian keamanan (soal nomor 3)
// ─────────────────────────────────────────────
class StorageComparison {
  // BEFORE: Data disimpan plaintext (TIDAK AMAN)
  static Map<String, String> plaintextExample = {
    'user_pin': '1234',                    // PIN tersimpan polos!
    'balance': '5000000',
    'last_transaction_to': '081234567890', // Nomor tujuan terlihat jelas
    'last_amount': '500000',
  };

  // AFTER: Data disimpan terenkripsi (AMAN)
  static Map<String, String> encryptedExample = {
    'user_pin': 'a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3', // SHA-256 hash
    'balance': 'dGhpcyBpcyBlbmNyeXB0ZWQ=',             // Base64 encoded
    'last_transaction_to': 'YjgxMjM0NTY3ODkw',          // Nomor terenkripsi
    'last_amount': 'NTAwMDAw',                           // Jumlah terenkripsi
  };
}
