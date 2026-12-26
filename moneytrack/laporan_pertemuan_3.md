# Laporan Pertemuan 3: MoneyTrack

**Nama:** Putri Ayu Lestari
**NPM:** 2410010225

## 1. Screenshot Fitur

### 1.1 Daftar Akun (dengan Total Saldo)
![Daftar Akun](screenshots/account_list.png)

### 1.2 Form Akun
![Form Akun](screenshots/account_form.png)

### 1.3 Kategori Pengeluaran
![Kategori Pengeluaran](screenshots/category_list_pengeluaran.png)

### 1.4 Kategori Pemasukan
![Kategori Pemasukan](screenshots/category_list_pemasukan.png)

### 1.5 Form Kategori
![Form Kategori](screenshots/category_form.png)

### 1.6 Kelola Tag
![Kelola Tag](screenshots/tag_management.png)

## 2. Formatter Rupiah Saat Mengetik

| Diketik | Tampilan |
|---|---|
| 1 | Rp 1 |
| 12 | Rp 12 |
| 1200 | Rp 1.200 |
| 12000 | Rp 12.000 |

![Input 1](screenshots/formatter_rupiah_1.png)
![Input 12](screenshots/formatter_rupiah_12.png)
![Input 1200](screenshots/formatter_rupiah_1200.png)
![Input 12000](screenshots/formatter_rupiah_12000.png)

## 3. Mengapa Kategori Sistem Tidak Boleh Dihapus?

Kategori sistem (`is_system = true`) adalah kategori bawaan yang dibuat otomatis untuk setiap workspace, misalnya Makan & Minum, Transportasi, dan Gaji. Kategori ini menjadi dasar pengelompokan data keuangan, sehingga harus selalu tersedia.

Setiap transaksi nantinya terhubung ke sebuah kategori melalui ID-nya. Jika kategori dihapus, transaksi lama akan menunjuk ke data yang sudah tidak ada (*orphan*). Pada fitur laporan di Pertemuan 7, hal ini merusak integritas data: transaksi tersebut bisa hilang dari rincian per kategori, sehingga jumlah seluruh kategori tidak sama dengan total pemasukan atau pengeluaran. Grafik dan perbandingan antarbulan pun menjadi menyesatkan.

Kategori sistem juga menjaga konsistensi. Semua workspace memiliki kerangka kategori yang sama, sehingga pengguna selalu punya pilihan saat mencatat transaksi, termasuk kategori Lain-lain untuk hal yang tidak cocok di kategori lain.

Karena itu, perlindungan diterapkan di *repository*, bukan hanya dengan menonaktifkan tombol di UI. Method `update` dan `delete` menolak kategori sistem, sehingga aturan tetap berlaku walaupun halaman diakses lewat jalur lain.