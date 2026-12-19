# Panduan RBAC — PKEK New Gen3

Sistem Role & Permission yang diterapkan di `index.html` + `firestore.rules`.

## Role (5 role login + PUBLIC)

| Role | Keterangan |
|---|---|
| `member` | Anggota keluarga — lihat data paguyuban, keuangan pribadi, ajukan perubahan |
| `management` | Pengurus — kelola kegiatan, anggota, persetujuan perubahan, pantau laporan |
| `treasurer` | Bendahara — seluruh administrasi keuangan, iuran, kas, dansos, arisan |
| `admin` | Administrator operasional — akun, master data, pengaturan, cadangan, audit |
| `superadmin` | Kewenangan tertinggi — semua Admin + role, permission, konfigurasi keamanan |
| PUBLIC | Pengunjung tanpa login — hanya halaman profil publik (bila diaktifkan) |

Migrasi otomatis dari role lama: `anggota→member`, `pengurus→management`, `bendahara→treasurer`, `admin→superadmin` (dijalankan `normalizeApp` saat data dimuat).

## Permission

28 permission didefinisikan di `PERMISSIONS` (index.html), dikelompokkan per domain
(members, genealogy, events, organisasi, finance, arisan, users, roles, approvals, audit, settings).

- Default per role ada di `ROLE_PERMISSIONS` (least privilege).
- Super Admin dapat menimpa per role lewat tab **Manajemen → Role & Akses**
  (disimpan di `APP.settings.rbac.roles`, tanpa ubah kode).
- Per-user override opsional via field `user.perms` ({permission: true/false}).
- API cek: `hasPerm('finance.view_all')`, `can.hasPerm(...)`, dan method lama `can.*`
  tetap berfungsi sebagai wrapper.

## Approval Center

Perubahan data penting **selalu** menjadi pengajuan `PENDING` di slice `changeRequests`,
KECUALI oleh Super Admin (bypass, tetap tercatat di audit):

- Tambah/ubah/hapus **anggota** (form Manajemen → Anggota)
- Tambah/ubah/hapus **orang silsilah** (form Silsilah)

Alur: pengaju submit → muncul di tab **Persetujuan** → pengurus berwenang
(`approvals.manage` / `members.approve` / `genealogy.approve`) menyetujui/menolak
dengan keterangan wajib. **Pengaju tidak bisa memproses pengajuannya sendiri.**
Saat disetujui, perubahan diterapkan ke data asli.

## Privasi Publik

Tab **Manajemen → Privasi & Publik** (Admin/Super Admin):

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
- Reads dibatasi per slice (mis. `iuranPayments` hanya `finance.view_all` atau
  milik sendiri via `anggotaId`; `kasPengeluaran`/`financialTransactions` hanya
  `finance.view_all`; `auditLog` hanya `audit.view`; `users` masih terbaca semua
  akun login — passHash residual, lihat catatan risiko).
- Writes dibatasi per permission; role `admin`/`superadmin` hanya bisa ditulis
  Super Admin.

### Deploy rules

1. Firebase Console → project `pkek2-2027` → Firestore Database → Rules.
2. Paste isi `firestore.rules` → Publish.
3. Login sebagai Super Admin (`admin`/`admin123` atau akun superadmin lain) —
   aplikasi otomatis menulis `roleIndex` semua pengguna + `_locked`.
4. Uji: login sebagai Member → coba buka console Firestore / edit data →
   harus ditolak `permission-denied`.

## Catatan risiko yang tersisa

- **passHash** masih ikut terbaca semua akun login (slice `users`). Mitigasi
  jangka panjang: verifikasi password sepenuhnya via Firebase Auth (hapus
  fallback passHash) atau pindahkan passHash ke Cloud Function.
- Mode **Lokal** (Firebase nonaktif) tidak bisa di-enforce server-side —
  pembatasan hanya di klien.
- `changeRequests` write di rules terbuka untuk semua akun login (app yang
  menegakkan approval); pertimbangkan Cloud Function untuk approval atomik.
- Rate limiting login bersifat client-side (localStorage) — menaikkan hambatan
  brute-force, bukan pengganti proteksi Firebase Auth.
