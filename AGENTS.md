# Catatan Proyek — PKEK New Gen3

Aplikasi paguyuban satu file `index.html` (HTML + CSS + JS vanilla, tanpa build). Data disimpan di `localStorage` dan opsional tersinkron ke Firebase Firestore.

## Aturan Konvensi

- **Popup/dialog berisi daftar nama/orang wajib diurutkan alfabetis** (A–Z) memakai `localeCompare(..., 'id', { sensitivity: 'base' })` atau helper `sortNamaPanggilan` yang sudah ada. Berlaku untuk semua popup baru ke depan.
- Perubahan data selalu lewat `saveApp([slice])` lalu re-render halaman terkait.
- Izin aksi mengikuti objek `can` (mis. `can.editPengaturan()` khusus admin, `can.editFinance()` admin+bendahara, `can.drawArisan()`/`can.editArisanPay()` admin+bendahara).
- Gambar yang diupload selalu dikompres dulu via `compressProofImage(file, maxSize)` sebelum disimpan sebagai dataURL.
- Tanggal tampil di tabel memakai `tglShort` (DD/MMM/YY) dan bulan periode memakai `monthLabelShort` (MMM/YY) untuk menghemat lebar kolom.

## Struktor Data

- `APP.settings.homeBanners` — iklan slideshow beranda (maks 6).
- `APP.settings.kepengurusan` — bagan kepurusan `{ periodeMulai, jabatan: [{id, nama, personId}] }`, dikelola admin.
- `APP.arisan` — arisan: `participants`, `schedule` (slot dengan `winnerId`, `originalWinner*`, `paidByIds`, `disbursed`, `transferProof`, `disbursedBy`), `changeLog`.
