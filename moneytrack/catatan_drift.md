# Catatan Drift

## 1. Perbedaan AppProfile (data class) dengan AppProfilesCompanion

`AppProfile` adalah data class hasil baca: semua field wajib terisi dan bersifat read-only (final). Dipakai untuk menampung baris yang diambil dari database.

`AppProfilesCompanion` dipakai untuk menulis (insert/update): setiap field dibungkus `Value`, sehingga bisa diisi sebagian dan sisanya dibiarkan absen.

## 2. Kapan memakai Value() dalam Companion

`Value` dipakai untuk memberi tahu Drift apakah sebuah kolom ikut ditulis atau tidak.

- `Value(x)` berarti kolom diisi dengan x, termasuk `Value(null)` untuk mengisi NULL.
- `Value.absent()` berarti kolom tidak disentuh, sehingga nilai default atau nilai lama tetap dipakai.

Pada `.insert()`, kolom wajib diisi langsung tanpa `Value`, sedangkan kolom opsional atau yang punya default memakai `Value(...)`.

## 3. Mengapa .g.dart tidak boleh diedit manual

File itu dihasilkan otomatis oleh build_runner dari definisi tabel. Setiap kali build_runner dijalankan, file ditimpa, sehingga perubahan manual akan hilang. Perubahan yang benar dilakukan di sumbernya (class tabel di `app_database.dart` atau folder `tables`), lalu kode digenerate ulang.
