# Panduan RBAC â€” PKEK New Gen3

Sistem Role & Permission yang diterapkan di `index.html` + `firestore.rules`.

## Role (5 role login + PUBLIC)

| Role | Keterangan |
|---|---|
| `member` | Anggota keluarga â€” lihat data paguyuban, keuangan pribadi, ajukan perubahan |
| `management` | Pengurus â€” kelola kegiatan, anggota, persetujuan perubahan, pantau laporan |
| `treasurer` | Bendahara â€” seluruh administrasi keuangan, iuran, kas, dansos, arisan |
| `admin` | Administrator operasional â€” akun, master data, pengaturan, cadangan, audit |
| `superadmin` | Kewenangan tertinggi â€” semua Admin + role, permission, konfigurasi keamanan |
| PUBLIC | Pengunjung tanpa login â€” hanya halaman profil publik (bila diaktifkan) |

Migrasi otomatis dari role lama: `anggotaâ†’member`, `pengurusâ†’management`, `bendaharaâ†’treasurer`, `adminâ†’superadmin` (dijalankan `normalizeApp` saat data dimuat).

## Permission

29 permission didefinisikan di `PERMISSIONS` (index.html), dikelompokkan per domain
(members, genealogy, events, organisasi, finance, arisan, users, roles, approvals, audit, settings).

- Default per role ada di `ROLE_PERMISSIONS` (least privilege).
- Super Admin dapat menimpa per role lewat tab **Manajemen â†’ Role & Akses**
  (disimpan di `APP.settings.rbac.roles`, tanpa ubah kode).
- Per-user override opsional via field `user.perms` ({permission: true/false}).
- API cek: `hasPerm('finance.view_all')`, `can.hasPerm(...)`, dan method lama `can.*`
  tetap berfungsi sebagai wrapper.

## Approval Center

Perubahan data penting **selalu** menjadi pengajuan `PENDING` di slice `changeRequests`,
KECUALI oleh Super Admin (bypass, tetap tercatat di audit) dan KECUALI perubahan
**silsilah** oleh pemegang permission `genealogy.direct` (mis. role kustom
"Sekretaris" — bypass hanya untuk jenis `silsilah`, `anggota` tetap approval):

- Tambah/ubah/hapus **anggota** (form Manajemen â†’ Anggota)
- Tambah/ubah/hapus **orang silsilah** (form Silsilah)

Alur: pengaju submit â†’ muncul di tab **Persetujuan** â†’ pengurus berwenang
(`approvals.manage` / `members.approve` / `genealogy.approve`) menyetujui/menolak
dengan keterangan wajib. **Pengaju tidak bisa memproses pengajuannya sendiri.**
Saat disetujui, perubahan diterapkan ke data asli.

## Privasi Publik

Tab **Manajemen â†’ Privasi & Publik** (Admin/Super Admin):

- Toggle visibilitas per bagian (profil, sejarah, visi, misi, pengurus, kegiatan,
  dokumentasi, info umum, mode silsilah publik: public/limited/private).
- Konten halaman publik (tentang, sejarah, visi, misi, kontak) disimpan di
  `APP.settings.publicContent`.
- Tombol **"Lihat Profil Publik"** di layar login membuka `#sec-publik` tanpa login.
- Aplikasi menulis mirror `paguyuban_v2/public` (hanya field aman) yang boleh
  dibaca publik di Firestore rules.

## Firestore Security Rules

File `firestore.rules` mengimplementasikan RBAC di server:

- Role/permission dibaca dari `paguyuban_v2/roleIndex/emails/<email>` yang ditulis
  aplikasi otomatis saat login / simpan akun (`syncRoleIndexUser`, `syncAllRoleIndex`).
- `roleIndex/emails/_locked` mengunci bootstrap: hanya permission yang berlaku
  setelah Super Admin pertama sinkron.
- Self-service roleIndex: user boleh menulis ulang doc `roleIndex` miliknya
  sendiri (email Auth == doc id) selama role non-privileged dan `perms` hanya
  berisi permission level-view â€” menjaga user tetap bisa sync setelah
  `authKey` berotasi tanpa membuka eskalasi privilege.
- Reads dibatasi per slice (mis. `iuranPayments` hanya `finance.view_all` atau
  milik sendiri via `anggotaId`; `kasPengeluaran`/`financialTransactions` hanya
  `finance.view_all`; `auditLog` hanya `audit.view`; `users` masih terbaca semua
  akun login â€” passHash residual, lihat catatan risiko).
- **Pengecualian**: slice `userDirectory` (daftar user TANPA passHash) boleh
  dibaca sesi `auth != null` termasuk Anonymous — agar login di browser baru
  (localStorage kosong) bisa menemukan akun lewat `pullLoginDirectory()` +
  fallback `loginWith` sebelum email Auth aktif.
- Writes dibatasi per permission; role `admin`/`superadmin` hanya bisa ditulis
  Super Admin.

### Deploy rules

1. Firebase Console â†’ project `pkek2-2027` â†’ Firestore Database â†’ Rules.
2. Paste isi `firestore.rules` â†’ Publish.
3. Login sebagai Super Admin (`admin`/`admin123` atau akun superadmin lain) â€”
   aplikasi otomatis menulis `roleIndex` semua pengguna + `_locked`.
4. Uji: login sebagai Member â†’ coba buka console Firestore / edit data â†’
   harus ditolak `permission-denied`.

## Catatan risiko yang tersisa

- **passHash** masih ikut terbaca semua akun login (slice `users`). Mitigasi
  jangka panjang: verifikasi password sepenuhnya via Firebase Auth (hapus
  fallback passHash) atau pindahkan passHash ke Cloud Function.
- Mode **Lokal** (Firebase nonaktif) tidak bisa di-enforce server-side â€”
  pembatasan hanya di klien.
- `changeRequests` write di rules terbuka untuk semua akun login (app yang
  menegakkan approval); pertimbangkan Cloud Function untuk approval atomik.
- Rate limiting login bersifat client-side (localStorage) â€” menaikkan hambatan
  brute-force, bukan pengganti proteksi Firebase Auth.

## Mode Realtime Database (RTDB)

Aplikasi HANYA memakai Realtime Database (Firestore sudah dinonaktifkan).
Config JSON wajib berisi `"databaseURL": "https://<proyek>-default-rtdb.<region>.firebasedatabase.app"`.

- Rules yang setara ada di `database.rules.json` â€” deploy di Firebase Console â†’
  **Realtime Database â†’ Rules** (JANGAN dipasang di Firestore Rules).
- Perbedaan penting vs Firestore rules: RTDB rules tidak mendukung functions,
  `hasAny`, maupun query filtering per-dokumen. Karena itu dokumen unit disimpan
  di path terpisah `paguyuban_v2/_u/<slice>/<sub>/<id>` dan permission disimpan
  sebagai map `permission_underscore: true` (bukan array `a.b`).
- Doc id roleIndex = email Auth dengan `.` diganti `_` (RTDB melarang `.` pada
  key); rules menghitung hal yang sama via `auth.token.email.replace('.', '_')`.
- Email Auth TIDAK berubah (`@pkek.paguyuban`) â€” akun Firebase Auth yang sudah
  ada langsung berlaku, tidak perlu buat ulang user.
- Kompromi keamanan yang diketahui: `iuranPayments` untuk `finance.view_own`
  tetap membaca SELURUH koleksi items (rules RTDB tidak bisa filter query);
  `kegiatanTriwulan` mengizinkan `events.view` menulis doc (untuk RSVP) â€” lebih
  longgar dari firestore.rules yang membatasi diff ke field `kehadiran`.
