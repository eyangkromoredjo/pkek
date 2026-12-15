# Panduan Menghubungkan Aplikasi ke Firebase

Aplikasi [Silsilah Keluarga.html](file:///C:/Users/GJ23/Downloads/PKEK%20New%20Gen3/Silsilah%20Keluarga.html) saat ini sudah berjalan langsung secara **lokal (offline)** menggunakan `localStorage`, sekaligus sudah memiliki **adapter Firebase Cloud Firestore** yang siap diaktifkan kapan saja.

---

## 1. Membuat Proyek Firebase
1. Buka [Firebase Console](https://console.firebase.google.com/) dan login menggunakan akun Google Anda.
2. Klik **Add project / Tambah proyek**, beri nama misalnya `paguyuban-keluarga`, lalu ikuti langkah hingga selesai.

## 2. Mengaktifkan Cloud Firestore
1. Di menu sebelah kiri, pilih **Build → Firestore Database**.
2. Klik **Create database**.
3. Pilih lokasi server terdekat (misalnya `asia-southeast2` untuk Jakarta atau `asia-southeast1` untuk Singapura).
4. Untuk uji coba awal, pilih **Start in test mode** (atau atur Rules di tab **Rules**).

Contoh **Firestore Security Rules** awal untuk koleksi `paguyuban_v2`:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /paguyuban_v2/{doc} {
      allow read, write: if true;
    }
  }
}
```
> **Catatan Keamanan:** Untuk penggunaan jangka panjang di internet publik, disarankan mengaktifkan **Firebase Authentication** dan memperketat aturan `allow read, write: if request.auth != null;` agar data tidak diakses pihak luar proyek.

## 3. Mendapatkan `firebaseConfig`
1. Masuk ke **Project Settings** (ikon roda gigi di kiri atas Firebase Console).
2. Pada bagian **Your apps**, klik ikon Web (`</>`).
3. Daftarkan nama aplikasi (misal `Paguyuban Web`), lalu salin objek `firebaseConfig` yang muncul, contohnya:
```json
{
  "apiKey": "AIzaSy...",
  "authDomain": "paguyuban-keluarga.firebaseapp.com",
  "projectId": "paguyuban-keluarga",
  "storageBucket": "paguyuban-keluarga.appspot.com",
  "messagingSenderId": "1234567890",
  "appId": "1:1234567890:web:abcdef123456"
}
```

## 4. Menghubungkan di Dalam Aplikasi
1. Buka `Silsilah Keluarga.html` dan login sebagai **Admin** (`admin` / `admin123` — segera ubah password bawaan di menu Akun Pengguna).
2. Buka menu **Manajemen → Database Firebase**.
3. Tempel `firebaseConfig` ke kolom yang tersedia, lalu klik **Simpan & Hubungkan Firebase**.
4. Klik **Unggah Data Lokal ke Firebase** untuk mengirim data awal (silsilah, aturan, anggota, iuran, catatan kas, transaksi kas/dana sosial, arisan, dan akun) ke Firestore.
5. Setelah terhubung, perubahan data akan tersinkron otomatis secara real-time antar perangkat yang menggunakan konfigurasi Firebase yang sama.

## 5. Membuat Akun Pribadi untuk Anggota dan Pengurus
1. Login sebagai Admin, lalu buka **Manajemen → Akun Pengguna**.
2. Klik **Buat akun Anggota untuk semua yang belum punya** untuk membuat akun bagi setiap orang yang masih hidup dan belum memiliki akun. Username dibuat dari nama panggilan; jika nama panggilan kosong digunakan nama lengkap, dan username duplikat diberi akhiran angka. Password awal semua akun Anggota adalah `12345678`.
3. Simpan daftar kredensial yang tampil atau unduh CSV, lalu bagikan username dan password secara pribadi kepada masing-masing pemilik. Password awal sama untuk semua akun sehingga jangan dibagikan di grup publik. Saat login pertama, anggota wajib membuat password baru minimal 8 karakter. Tombol **Batal (Keluar)** membatalkan proses dan mengeluarkan pengguna; password tetap wajib diganti pada login berikutnya. Semua akun massal berlevel **Anggota**.
4. Untuk membuat satu akun manual atau menetapkan peran **Pengurus/Bendahara/Admin**, klik **Tambah Akun Pengguna**, pilih orang hidup dari silsilah (Trah, Mantu, Angkat, maupun Luar trah), lalu tetapkan level serta izin login. Akun Anggota memakai password awal `12345678`; Pengurus/Bendahara/Admin menggunakan password yang ditetapkan Admin. Hanya Bendahara/Admin yang dapat mencatat pembayaran iuran serta pemasukan/pengeluaran kas dan dana sosial; Pengurus hanya dapat melihat laporan keuangan. Bendahara/Admin dapat mengubah atau menghapus transaksi yang salah dari tabel laporan, dan saldo akan dihitung ulang. Satu orang hanya dapat ditautkan ke satu akun. Akun non-Admin yang tidak tertaut ke orang hidup tidak dapat login.
5. Setiap pengguna dapat mengganti password melalui tombol **Ganti Password**. Perubahan data silsilah menyimpan username editor; Admin dan pengguna dapat melihat **Riwayat perubahan**. Perubahan dan penghapusan tercatat pada riwayat silsilah.

> **Catatan:** Akun pada menu ini adalah akun aplikasi, bukan akun Firebase Authentication. Untuk menerapkan izin yang tidak dapat dilewati di lingkungan internet publik, autentikasi dan pembatasan akses data harus ditegakkan melalui Firebase Authentication dan Firestore Security Rules.

## 6. (Opsional) Menyimpan Config Permanen & Hosting Online
Jika ingin semua anggota membuka satu link web yang langsung terhubung ke Firebase tanpa mengisi konfigurasi per perangkat:
1. Buka `Silsilah Keluarga.html` dengan editor teks.
2. Cari baris `var DEFAULT_FIREBASE_CONFIG = null;` di bagian atas `<script>`.
3. Ganti `null` dengan objek `firebaseConfig` milik Anda.
4. Upload folder proyek (salin/rename menjadi `index.html`) ke **Firebase Hosting** dengan perintah:
```bash
npm install -g firebase-tools
firebase login
firebase init hosting
firebase deploy
```

