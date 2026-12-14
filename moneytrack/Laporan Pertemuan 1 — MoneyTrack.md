Laporan Pertemuan 1 — MoneyTrack

Nama: Putri Ayu Lestari
NPM : 2410010225

1. Screenshot 5 Tab

### Home

![Screenshot Home](screenshots/home.png)

### Transaksi

![Screenshot Transaksi](screenshots/transaksi.png)

### Anggaran

![Screenshot Anggaran](screenshots/anggaran.png)

### Laporan

![Screenshot Laporan](screenshots/laporan.png)

### Profil

![Screenshot Profil](screenshots/profil.png)

2. Smoke Test Database

![Screenshot Smoke Test Database](screenshots/smoke_test.png)

3. Mengapa Clean Architecture memisahkan domain dari presentation?

Clean Architecture memisahkan domain dari presentation supaya aturan bisnis aplikasi tidak bergantung pada tampilan maupun framework. Domain berisi entity dan aturan murni dalam Dart, tanpa import Flutter. Dengan begitu, logika seperti perhitungan saldo atau validasi transaksi bisa diuji dengan unit test yang cepat, tanpa emulator. Pemisahan ini juga membuat perubahan lebih aman: kalau desain UI diganti, atau widget diganti dengan framework lain, domain tidak perlu disentuh. Sebaliknya, kalau database berubah dari SQLite ke layanan lain, presentation tidak terpengaruh karena hanya berhubungan lewat repository. Hasilnya kode lebih mudah dirawat, mudah diuji, dan setiap lapisan punya tanggung jawab yang jelas sehingga bug lebih mudah dilacak.
