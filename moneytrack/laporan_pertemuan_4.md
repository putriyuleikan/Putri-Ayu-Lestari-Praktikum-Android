# Laporan Praktikum MoneyTrack: Pertemuan 4

**Nama:** Putri Ayu Lestari
**NPM:** 2410010225

## 1. Screenshot Fitur Transaksi

### 1.1 List Transaksi (dengan Summary)
![List transaksi](screenshots/transaksi_list.png)

### 1.2 Form Pengeluaran
![Form pengeluaran](screenshots/form_expense.png)

### 1.3 Form Transfer
![Form transfer](screenshots/form_transfer.png)

### 1.4 Form Refund (terisi otomatis)
![Form refund](screenshots/form_refund.png)

### 1.5 Detail Transaksi
![Detail transaksi](screenshots/transaksi_detail.png)

## 2. Skenario Refund

Pengeluaran Rp 100.000, lalu refund Rp 30.000. Summary menunjukkan pengeluaran bersih Rp 70.000 dan pemasukan tidak bertambah.

![Net expense 70.000](screenshots/net_expense.png)

## 3. Mengapa Transfer Disimpan 1 Baris, Bukan 2?

Transfer adalah satu kejadian: uang berpindah dari satu akun ke akun lain. Karena itu MoneyTrack menyimpannya sebagai satu baris berisi `account_id` (sumber), `destination_account_id` (tujuan), dan satu nominal. `BalanceCalculator` lalu menghasilkan dua efek dari baris tersebut, yaitu mengurangi saldo sumber dan menambah saldo tujuan.

Jika disimpan sebagai dua baris (keluar dari A dan masuk ke B), keduanya harus selalu sinkron, dan ini membuka peluang bug. Contoh: saya mentransfer Rp 200.000 dari BCA ke Cash, lalu sadar nominalnya seharusnya Rp 150.000. Saya mengedit baris keluar di BCA, tetapi baris masuk di Cash tidak ikut berubah. BCA berkurang Rp 150.000, sedangkan Cash tetap bertambah Rp 200.000. Total kekayaan naik Rp 50.000 padahal tidak ada uang masuk. Hal serupa terjadi jika hanya satu baris yang dihapus: saldo sumber kembali, tetapi uang di akun tujuan tetap ada, sehingga uang seolah tercipta dua kali.

Dua baris juga menyulitkan laporan. Baris keluar bisa terhitung sebagai pengeluaran dan baris masuk sebagai pemasukan, sehingga kedua angka membengkak. Dengan satu baris, edit dan hapus otomatis berlaku untuk kedua akun, total saldo tidak berubah oleh transfer, dan transfer mudah dikecualikan dari ringkasan pemasukan dan pengeluaran.

Kesimpulannya, satu baris menjadi satu sumber kebenaran: tidak ada pasangan data yang bisa hilang sebelah atau berbeda nilai, sehingga saldo yang dihitung dari transaksi tetap dapat dipercaya.