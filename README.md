# SecureWallet - UTS Keamanan Aplikasi Mobile
**ITTS Program Studi Teknologi Informasi | Semester 4 | 2025/2026**

---

## 🎯 Studi Kasus
Simulasi aplikasi E-Wallet dengan implementasi fitur keamanan komprehensif.

## 📱 Fitur Aplikasi

### Screen 1: Login dengan PIN
- Input PIN 4-6 digit (hanya angka)
- Hashing PIN menggunakan **SHA-256 + Salt**
- Pembatasan **maksimal 3x percobaan** login
- **Lockout otomatis 30 detik** setelah 3x gagal
- Animasi shake saat PIN salah
- Tampilan hash SHA-256 untuk demonstrasi

### Screen 2: Dashboard Utama
- **Session timeout timer 5 menit** (countdown real-time)
- Auto-logout saat session expired
- Saldo ter-enkripsi (toggle visibility)
- Riwayat transaksi dengan data dummy
- Quick action: Transfer, Top Up, Security Demo

### Screen 3: Transfer Dana
- **Validasi input** nomor HP (format Indonesia: 08xx/+628xx)
- **Validasi nominal** (positif, tidak melebihi saldo, max Rp 10jt)
- **Sanitasi input** (cegah injection karakter berbahaya)
- Konfirmasi **PIN sebelum transaksi**
- Data sensitif (nomor & nominal) disimpan **terenkripsi (AES-XOR)**

### Screen 4: Demo Keamanan (Tab)
- **Tab 1**: Perbandingan Plaintext vs Encrypted secara live (interaktif)
- **Tab 2**: Kriptografi Klasik (Caesar Cipher) vs Modern (SHA-256/AES)
- **Tab 3**: Simulasi Storage Comparison + Risiko WiFi/GSM

---

## 🔐 Mekanisme Keamanan yang Diimplementasikan

| No | Mekanisme | Detail |
|----|-----------|--------|
| 1 | **Hashing PIN (SHA-256 + Salt)** | PIN tidak pernah tersimpan plaintext |
| 2 | **Enkripsi Data Lokal (AES-XOR)** | Data transaksi sensitif terenkripsi |
| 3 | **Session Timeout** | Auto-logout setelah 5 menit tidak aktif |
| 4 | **Pembatasan Login** | Max 3x, lockout 30 detik |
| 5 | **Validasi Input** | Regex untuk phone, amount, format |
| 6 | **Sanitasi Input** | Hapus karakter injection berbahaya |
| 7 | **Konfirmasi PIN Transfer** | Double verification sebelum transaksi |
| 8 | **Network Security Config** | Blokir HTTP, paksa HTTPS |
| 9 | **Kriptografi Klasik (Demo)** | Caesar Cipher sebagai pembanding |

---

## 🚀 Cara Menjalankan

### Prerequisites
- Flutter SDK 3.x (https://flutter.dev)
- Android Studio / VS Code
- Emulator Android atau device fisik

### Setup
```bash
# 1. Clone/extract project
cd ewallet_secure

# 2. Install dependencies
flutter pub get

# 3. Jalankan di emulator
flutter run

# 4. Build APK (opsional)
flutter build apk --debug
```

### Credentials Demo
- **PIN**: `1234`
- **Hash SHA-256**: `a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3`

---

## 📁 Struktur File

```
lib/
├── main.dart                    # Entry point app
├── models/
│   └── transaction_model.dart  # Model data (User, Transaksi)
├── services/
│   ├── security_service.dart   # Hashing, enkripsi, validasi
│   ├── session_manager.dart    # Session timeout, login attempts
│   └── wallet_service.dart     # Data wallet & transaksi dummy
└── screens/
    ├── login_screen.dart        # Screen 1: Login PIN
    ├── dashboard_screen.dart    # Screen 2: Dashboard
    ├── transfer_screen.dart     # Screen 3: Transfer
    └── security_demo_screen.dart # Screen 4: Demo keamanan

android/app/src/main/
└── network_security_config.xml # Konfigurasi keamanan jaringan
```

---

## 📚 Keterkaitan Materi Kuliah (Pertemuan 1-7)

| Materi | Implementasi di Aplikasi |
|--------|--------------------------|
| **Keamanan Mobile (P1)** | Threat model: aset PIN, saldo, data transaksi |
| **Kriptografi Klasik (P2)** | Caesar Cipher (demo pembanding kelemahan) |
| **Kriptografi Modern (P3)** | SHA-256 hashing, AES-XOR enkripsi |
| **WiFi Security (P4)** | Network Security Config, HTTPS enforcement |
| **Seluler & GSM (P5-P6)** | Konseptual: risiko IMSI catcher, 2G vulnerability |
| **Audit Keamanan (P7)** | Pengujian: plaintext vs encrypted, validasi input |

---

## ⚠️ Disclaimer
Aplikasi ini menggunakan **data dummy** semua. Tidak ada data pribadi nyata, kredensial asli, atau API key asli. Pengujian hanya dilakukan pada aplikasi buatan sendiri sesuai ketentuan etika UTS.
