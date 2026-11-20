# Gizilens 🥗📱
**Sistem Monitoring Gizi dan Tumbuh Kembang Ibu & Balita Berbasis AI**

Gizilens adalah platform kesehatan digital yang dirancang untuk membantu ibu hamil dan orang tua dalam memantau asupan gizi serta tumbuh kembang anak secara presisi. Platform ini mengintegrasikan teknologi **Computer Vision** dan **Retrieval-Augmented Generation (RAG)** untuk memberikan rekomendasi gizi yang dipersonalisasi berdasarkan dataset Tabel Komposisi Pangan Indonesia (TKPI).

---

## 🏗️ Arsitektur Sistem

Gizilens menggunakan arsitektur modern yang menghubungkan aplikasi mobile dengan infrastruktur cloud secara real-time:

- **Frontend Client**: Dikembangkan menggunakan framework Flutter untuk platform Android dan iOS.
- **Backend API**: Menggunakan Laravel 13 sebagai pusat logika bisnis, manajemen data, dan integrator AI.
- **Vector Intelligence**: Memanfaatkan Pinecone sebagai database vektor untuk pencarian data nutrisi secara semantik (RAG).
- **AI Core**: Menggunakan model Google Gemini 3.1 Flash Lite Preview melalui OpenRouter API untuk analisis gambar makanan dan asisten chatbot kesehatan.

---

## 🛠️ Spesifikasi Teknologi

### **1. Frontend (Mobile App)**
*   **Framework**: Flutter 3.x
*   **Minimum Android SDK**: mengikuti Flutter SDK (API 24 pada Flutter 3.47.4)
*   **Library Utama**:
    *   `flutter_riverpod`: Manajemen state reaktif dan terstruktur.
    *   `go_router`: Sistem navigasi deklaratif.
    *   `fl_chart`: Visualisasi grafik pertumbuhan (Weight/Height).
    *   `pdf` & `printing`: Modul pembuatan laporan gizi dalam format PDF.
    *   `shared_preferences`: Penyimpanan lokal untuk session token dan cache.

### **2. Backend (API Server)**
*   **Framework**: Laravel 13 (PHP 8.3)
*   **Database Relasional**: MySQL
*   **Vector Database**: Pinecone (Namespace: `tkpi-indonesia`)
*   **Autentikasi**: Laravel Sanctum (Token-based Authentication)
*   **Production URL**: [be-gizilens.maulanaap.my.id](https://be-gizilens.maulanaap.my.id)

---

## 🧠 Logika Algoritma AI & RAG

Aplikasi ini mengimplementasikan alur **Retrieval-Augmented Generation (RAG)** untuk memastikan akurasi data gizi:

1.  **Analisis Gambar**: OpenRouter (Gemini 3.1 Flash Lite Preview) mendeteksi jenis makanan dari foto yang diunggah.
2.  **Pencarian Semantik**: Sistem melakukan embedding pada nama makanan dan mencari kecocokan data nutrisi pada **Pinecone** (Dataset TKPI).
3.  **Injeksi Konteks**: Data nutrisi resmi hasil pencarian digabungkan dengan profil medis pengguna (status kehamilan, alergi, usia anak).
4.  **Generasi Final**: Model AI menghitung estimasi kalori dan memberikan rekomendasi personal (Dianjurkan/Perhatian/Hindari) berdasarkan profil pengguna.

---

## 🔗 Dokumentasi API

Seluruh komunikasi data menggunakan format JSON melalui Base URL: `https://be-gizilens.maulanaap.my.id/api`

### **Modul Autentikasi**
- `POST /register`: Pendaftaran pengguna baru.
- `POST /verify-otp`: Verifikasi akun melalui kode OTP.
- `POST /login`: Masuk ke sistem dan mendapatkan token.

### **Modul Profil & Anak**
- `GET /profile`: Mengambil data profil lengkap pengguna.
- `PUT /profile/mother`: Memperbarui data medis ibu (status kehamilan, alergi).
- `POST /profile/child`: Menambah profil anak baru.

### **Modul AI & Riwayat**
- `POST /scan`: Proses analisis makanan menggunakan sistem RAG.
- `GET /food-logs`: Mengambil riwayat konsumsi makanan.
- `GET /dashboard/summary`: Mendapatkan ringkasan capaian gizi harian.
- `POST /chatbot`: Interaksi dengan Gizilens AI.

### **Modul Pertumbuhan**
- `GET /growth-records`: Mengambil data histori berat dan tinggi badan.
- `POST /growth-records`: Menyimpan data pengukuran pertumbuhan baru.

---

## 🚀 Panduan Penggunaan

### Menjalankan di iOS Simulator (macOS)

Jika proyek berada di Documents/iCloud, siapkan folder build lokal terlebih dahulu:

```sh
bash scripts/prepare_ios_build.sh
flutter pub get
open -a Simulator
flutter run -d "iPhone 16 Plus"
```

Script mengarahkan `build` ke `~/Library/Caches/gizilens-flutter/` dengan symlink
agar metadata File Provider (`com.apple.FinderInfo`) tidak menyebabkan kegagalan
codesign `resource fork, Finder information, or similar detritus not allowed`.
Source proyek tetap di lokasi semula dan build lama dipertahankan. Setelah setup,
`flutter run` bisa digunakan seperti biasa. Jalankan script kembali setelah
`flutter clean` jika symlink `build` terhapus. Gunakan `flutter devices` untuk
melihat nama simulator lain yang tersedia.

### Toolchain Android dan build release

Konfigurasi multiplatform menggunakan Flutter 3.47.4, JDK 17, Gradle 8.14.3,
Android Gradle Plugin 8.11.1, dan Kotlin 2.2.20. Versi compile/target SDK dan NDK
mengikuti Flutter SDK. Instal Android SDK dan setujui lisensinya melalui Android
Studio, lalu periksa `flutter doctor -v`.

Jika Android Studio menyediakan Java yang lebih baru dan tidak kompatibel dengan
Gradle, arahkan Flutter ke instalasi JDK 17 (pengaturan ini berlaku untuk Flutter
pada komputer tersebut):

```sh
flutter config --jdk-dir="/path/to/jdk-17/Contents/Home"
flutter pub get
flutter devices
flutter run -d <id-perangkat-android>
flutter build apk --release
flutter build appbundle --release
```

Perangkat fisik perlu USB debugging dan otorisasi ADB. Untuk emulator, buat AVD
melalui Android Studio Device Manager, lalu jalankan sebelum `flutter run`.
APK berada di `build/app/outputs/flutter-apk/app-release.apk`; AAB berada di
`build/app/outputs/bundle/release/app-release.aab`.

Konfigurasi release Android saat ini memakai **debug signing key** untuk pengujian
lokal. Siapkan signing key rilis sendiri sebelum distribusi ke Play Store.

Build iOS release tanpa signing (macOS dan Xcode):

```sh
bash scripts/prepare_ios_build.sh
flutter build ios --release --no-codesign
```

Hasilnya `build/ios/iphoneos/Runner.app`. Build ini bukan IPA bertanda tangan dan
belum dapat dipasang pada iPhone fisik. Untuk distribusi, siapkan Apple Developer
Team, sertifikat, dan provisioning profile di `ios/Runner.xcworkspace`, lalu
jalankan `flutter build ipa --release`.

Pengujian otomatis:

```sh
flutter test
flutter analyze
```

### Penggunaan aplikasi

1.  **Pendaftaran Akun**: Pengguna mendaftar dan memverifikasi profil medis awal.
2.  **Monitoring Gizi**: Ambil foto makanan melalui menu Scan. AI akan secara otomatis menghitung nutrisi dan memberikan saran berdasarkan kondisi kesehatan pengguna (misal: "Hindari" jika terdapat bahan pemicu alergi).
3.  **Pemantauan Tumbuh Kembang**: Input data berat dan tinggi badan secara berkala untuk melihat grafik tren sesuai standar WHO.
4.  **Ekspor Laporan**: Gunakan fitur ekspor PDF di halaman profil untuk mendapatkan laporan kesehatan lengkap yang siap dikonsultasikan ke tenaga medis.

---

*Proyek ini dikembangkan untuk **UNITY #14 - UNESA** | Gizilens - Solusi Inovatif Kesehatan Ibu & Anak.*
