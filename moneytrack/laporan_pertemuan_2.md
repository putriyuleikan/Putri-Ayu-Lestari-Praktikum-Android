# Laporan Praktikum MoneyTrack: Pertemuan 2

**Nama:** Putri Ayu Lestari
**NPM:** 2410010225

## 1. Screenshot setiap screen: Welcome, Create Profile, PIN Setup, Create Workspace, PIN Unlock, Home dengan switcher, Profile dengan biometric toggle

### 1.1 Welcome
![Welcome](screenshots/welcome.png)

### 1.2 Create Profile
![Create Profile](screenshots/buat_profile.png)

### 1.3 PIN Setup
![PIN Setup](screenshots/buat_pin.png)

### 1.4 Create Workspace
![Create Workspace](screenshots/buat_workspace.png)

### 1.5 PIN Unlock
![PIN Unlock](screenshots/pin_unlock.png)

### 1.6 Home dengan Workspace Switcher
![Home dengan switcher](screenshots/home_dengan_switcher.png)

### 1.7 Profile dengan Biometric Toggle
![Profile](screenshots/profile_dengan_biometric.png)

## 2. Bukti PIN Tersimpan sebagai Hash

Screenshot isi DB (app_profiles.pin_hash) membuktikan hash bukan plaintext

![pin_hash](screenshots/pin_hash.png)

## 3. Mengapa Salt Unik per User Penting, Padahal PIN-nya Sama?

Salt adalah nilai acak yang dibuat untuk setiap pengguna, lalu digabung dengan PIN sebelum di-hash. Pada MoneyTrack, salt berukuran 16 byte dibuat dengan `Random.secure()`, dan hash dihitung dari gabungan `salt:pin` menggunakan SHA-256.

Fungsi hash selalu menghasilkan keluaran yang sama untuk masukan yang sama. Tanpa salt, dua pengguna yang memakai PIN 123456 akan memiliki `pin_hash` yang identik. Orang yang membaca database langsung tahu bahwa PIN mereka sama, dan sekali satu hash berhasil ditebak, semua akun dengan hash tersebut ikut terbongkar.

Dengan salt unik, PIN yang sama menghasilkan hash yang berbeda. Penyerang harus menebak PIN untuk setiap pengguna secara terpisah, dan tidak bisa memakai tabel hash siap pakai (rainbow table) yang dihitung sebelumnya.

Namun, salt bukan pelindung tunggal. Salt disimpan bersama hash, sehingga tidak bersifat rahasia. PIN 6 digit hanya memiliki satu juta kemungkinan, sehingga satu hash masih dapat ditebak dengan cepat memakai SHA-256. Untuk aplikasi produksi, sebaiknya digunakan algoritma yang sengaja lambat seperti Argon2 atau bcrypt, serta pembatasan jumlah percobaan PIN.