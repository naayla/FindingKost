# 🏠 Finding Kost — Aplikasi Pencarian & Pengelolaan Kos Kampus

![Build & Release APK](https://github.com/naayla/FindingKost/actions/workflows/build-release.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.47.9-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.13.7-0175C2?logo=dart)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase)

Aplikasi mobile berbasis **Flutter** untuk pencarian, pemesanan, dan pengelolaan kos terdekat di sekitar area kampus **Universitas Sumatera Utara (USU), Medan**. Proyek ini dikembangkan untuk memenuhi tugas akhir mata kuliah **Pemrograman Mobile**.

---

## ✨ Fitur Utama

### 👤 Pencari Kos (Mahasiswa)
* **Autentikasi & Manajemen Akun**: Registrasi dan login aman menggunakan Firebase Authentication dengan pembagian peran (*role-based access*).
* **Katalog & Pencarian Kos**: Menjelajahi daftar kos di sekitar USU lengkap dengan detail harga, fasilitas, lokasi, dan ketersediaan kamar.
* **Booking & Riwayat Pesanan**: Mengajukan pemesanan kamar kos langsung dari aplikasi dan memantau status pesanan.
* **Navigasi Intuitif**: Dilengkapi *bottom navigation bar* dan manajemen *back-navigation* yang mulus antar-tab.

### 🏢 Pemilik Kos (Owner)
* **Kelola Properti Kos**: Menambah, memperbarui, dan menghapus data unit kos beserta rincian fasilitas dan tarif sewa.
* **Manajemen Pesanan Masuk (*Inbox*)**: Menerima atau mengelola pengajuan sewa dari calon penghuni kos secara *real-time*.

---

## 🛠️ Teknologi & Arsitektur

* **Framework**: Flutter (`3.47.9`) & Dart (`3.13.7`)
* **State Management**: Provider (`ChangeNotifier`)
* **Backend & Database**: Firebase Authentication & Cloud Firestore
* **CI/CD & Distribusi**: GitHub Actions (otomatisasi *build* & *release* APK yang ditandatangani dengan *production keystore*)

---

## 📦 Download Aplikasi (Release APK)

File instalasi Android (`app-release.apk`) dibangun secara otomatis melalui pipeline **GitHub Actions** dan sudah ditandatangani menggunakan *release keystore*.

👉 **[Unduh APK Terbaru di Halaman GitHub Releases](https://github.com/naayla/FindingKost/releases)**

---

## 🚀 Petunjuk Setup & Cara Menjalankan (Lokal)

### Persyaratan Sistem
* **Flutter SDK**: `3.47.9` (atau `^3.47.0`)
* **Dart SDK**: `3.13.7` (atau `^3.13.2`)
* **Editor**: Android Studio / Visual Studio Code
* **Perangkat**: Emulator Android atau perangkat fisik Android

### Langkah-Langkah Menjalankan Proyek
1. **Clone Repository**:
   ```bash
   git clone https://github.com/naayla/FindingKost.git
   cd FindingKost
