# Panduan Menghubungkan Aplikasi ke Firebase (Realtime Database)

Aplikasi `index.html` berjalan secara **lokal (offline)** menggunakan `localStorage`, sekaligus memiliki sinkronisasi opsional ke **Firebase Realtime Database (RTDB)** + Firebase Auth + Firebase Storage. Firestore TIDAK dipakai.

---

## 1. Membuat Proyek Firebase

1. Buka [Firebase Console](https://console.firebase.google.com/) dan login menggunakan akun Google Anda.
2. Klik **Add project / Tambah proyek**, beri nama misalnya `pkek2-2027`, lalu ikuti langkah hingga selesai.

## 2. Mengaktifkan Realtime Database

1. Di menu sebelah kiri, pilih **Build → Realtime Database**.
2. Klik **Create Database**.
3. Pilih lokasi server (misalnya `asia-southeast1` untuk Singapura atau `asia-southeast2` untuk Jakarta).
4. Untuk uji coba awal, mode **locked** bisa dinonaktifkan sementara; nanti wajib dipasang rules dari `database.rules.json`.

Setelah database dibuat, salin **URL database** Anda, contoh:
```
https://pkek2-2027-default-rtdb.asia-southeast1.firebasedatabase.app
```

## 3. Publish Security Rules

1. Di **Realtime Database → Rules**, hapus isi rules default.
2. Paste isi file `database.rules.json` (bagian `rules`) → **Publish**.
3. Rules ini sudah menerapkan RBAC per-slice — detailnya ada di `PANDUAN_RBAC.md`.

> **Jangan** paste rules ini di menu Firestore Rules — itu database yang berbeda dan tidak dipakai aplikasi.

## 4. Mengaktifkan Firebase Auth

Aplikasi memakai Firebase Auth email/password "tersembunyi" (email sintetis `@pkek.paguyuban` dibuat otomatis oleh aplikasi):

1. Di menu **Build → Authentication → Sign-in method**, aktifkan **Email/Password**.
2. Aktifkan juga provider **Anonymous** — dibutuhkan agar login di browser baru (localStorage kosong) bisa menarik direktori akun dulu.

## 5. (Opsional) Firebase Storage untuk Gambar

Bukti transfer arisan, dokumentasi kegiatan/anjangsana, dan banner beranda disimpan prioritas ke Firebase Storage; jika Storage tidak aktif, gambar disimpan sebagai dokumen cadangan di RTDB (`_img/`).

1. Di menu **Build → Storage**, klik **Get started** dan ikuti wizard.
2. Storage otomatis memakai bucket `projectId.firebasestorage.app` — tidak perlu konfigurasi tambahan di aplikasi.

## 6. Mendapatkan `firebaseConfig`

1. Masuk ke **Project Settings** (ikon roda gigi di kiri atas Firebase Console).
2. Pada bagian **Your apps**, klik ikon Web (`</>`).
3. Daftarkan nama aplikasi (misal `Paguyuban Web`), lalu salin objek `firebaseConfig` yang muncul. Pastikan objeknya memuat `databaseURL`, contohnya:

```json
{
  "apiKey": "AIzaSy...",
  "authDomain": "pkek2-2027.firebaseapp.com",
  "projectId": "pkek2-2027",
  "storageBucket": "pkek2-2027.firebasestorage.app",
  "messagingSenderId": "1234567890",
  "appId": "1:1234567890:web:abcdef123456",
  "databaseURL": "https://pkek2-2027-default-rtdb.asia-southeast1.firebasedatabase.app"
}
```

## 7. Menghubungkan di Dalam Aplikasi

1. Buka `index.html` dan login sebagai **Admin/Super Admin**.
2. Buka menu **Manajemen → Database Firebase**.
3. Tempel `firebaseConfig` ke kolom yang tersedia (pastikan `databaseURL` ikut terisi), lalu klik **Simpan & Hubungkan Firebase**.
4. Klik **Unggah Data Lokal ke Firebase** untuk mengirim data awal (silsilah, aturan, anggota, iuran, catatan kas, transaksi kas/dana sosial, arisan, dan akun) ke Realtime Database.
5. Setelah terhubung, perubahan data tersinkron otomatis antar perangkat yang memakai konfigurasi Firebase yang sama. Mode **Putuskan / Mode Lokal** memutus sinkronisasi dan kembali ke `localStorage` saja.

## 8. Membuat Akun Pribadi untuk Anggota dan Pengurus

1. Login sebagai Admin, lalu buka **Manajemen → Akun Pengguna**.
2. Klik **Buat akun Anggota untuk semua yang belum punya** untuk membuat akun bagi setiap orang yang masih hidup dan belum memiliki akun. Username dibuat dari nama panggilan; jika nama panggilan kosong digunakan nama lengkap, dan username duplikat diberi akhiran angka. Password awal semua akun Anggota adalah `12345678`.
3. Simpan daftar kredensial yang tampil atau unduh CSV, lalu bagikan username dan password secara pribadi kepada masing-masing pemilik. Password awal sama untuk semua akun sehingga jangan dibagikan di grup publik. Saat login pertama, anggota wajib membuat password baru minimal 8 karakter. Tombol **Batal (Keluar)** membatalkan proses dan mengeluarkan pengguna; password tetap wajib diganti pada login berikutnya. Semua akun massal berlevel **Anggota**.
4. Untuk membuat satu akun manual atau menetapkan peran **Pengurus/Bendahara/Admin**, klik **Tambah Akun Pengguna**, pilih orang hidup dari silsilah (Trah, Mantu, Angkat, maupun Luar trah), lalu tetapkan level serta izin login. Akun Anggota memakai password awal `12345678`; Pengurus/Bendahara/Admin menggunakan password yang ditetapkan Admin. Hanya Bendahara/Admin yang dapat mencatat pembayaran iuran serta pemasukan/pengeluaran kas dan dana sosial; Pengurus hanya dapat melihat laporan keuangan. Bendahara/Admin dapat mengubah atau menghapus transaksi yang salah dari tabel laporan, dan saldo akan dihitung ulang. Satu orang hanya dapat ditautkan ke satu akun. Akun non-Admin yang tidak tertaut ke orang hidup tidak dapat login.
5. Setiap pengguna dapat mengganti password melalui tombol **Ganti Password**. Perubahan data silsilah menyimpan username editor; Admin dan pengguna dapat melihat **Riwayat perubahan**. Perubahan dan penghapusan tercatat pada riwayat silsilah.

> **Catatan:** Akun pada menu ini adalah akun aplikasi; autentikasinya ditegakkan Firebase Auth + `database.rules.json` di server. `passHash` lokal tetap ada sebagai fallback saat mode Lokal (Firebase nonaktif) — pembatasan penuh hanya berlaku saat tersambung RTDB.

## 9. (Opsional) Config Permanen & Hosting Online

Jika ingin semua anggota membuka satu link web yang langsung terhubung ke Firebase tanpa mengisi konfigurasi per perangkat:

1. Buka `index.html` dengan editor teks.
2. Cari variabel `DEFAULT_FIREBASE_CONFIG` di bagian atas `<script>` (sudah berisi config default proyek `pkek2-2027`).
3. Ganti isinya dengan objek `firebaseConfig` milik Anda.
4. Upload folder proyek (pastikan file bernama `index.html`) ke **Firebase Hosting** dengan perintah:

```bash
npm install -g firebase-tools
firebase login
firebase init hosting
firebase deploy
```
