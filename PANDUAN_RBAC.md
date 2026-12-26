# Panduan RBAC — PKEK New Gen3

Sistem Role & Permission yang diterapkan di `index.html` + `database.rules.json` (Realtime Database).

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

29 permission didefinisikan di `PERMISSIONS` (index.html), dikelompokkan per domain
(members, genealogy, events, organisasi, finance, arisan, users, roles, approvals, audit, settings).

- Default per role ada di `ROLE_PERMISSIONS` (least privilege).
- Super Admin dapat menimpa per role lewat tab **Manajemen → Role & Akses**
  (disimpan di `APP.settings.rbac.roles`, tanpa ubah kode).
- Per-user override opsional via field `user.perms` ({permission: true/false}).
- Role kustom dibuat Super Admin di tab yang sama, disimpan di
  `APP.settings.rbac.customRoles` (`{key:'x_<slug>', label, desc, perms[]}`);
  `rolePerms`/`roleLabel`/`roleDesc` mengenalinya sehingga semua `hasPerm`/`can.*`
  jalan otomatis. `migrateUserRoles` TIDAK me-reset role kustom.
- API cek: `hasPerm('finance.view_all')`, `can.hasPerm(...)`, dan method lama `can.*`
  tetap berfungsi sebagai wrapper.

## Approval Center

Perubahan data penting **selalu** menjadi pengajuan `PENDING` di slice `changeRequests`,
KECUALI oleh Super Admin (bypass, tetap tercatat di audit) dan KECUALI perubahan
**silsilah** oleh pemegang permission `genealogy.direct` (mis. role kustom
"Sekretaris" — bypass hanya untuk jenis `silsilah`, `anggota` tetap approval):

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
  dibaca publik di rules RTDB.

## Realtime Database Security Rules

File `database.rules.json` mengimplementasikan RBAC di server (deploy di
Firebase Console → **Realtime Database → Rules**):

- Role/permission dibaca dari `paguyuban_v2/_u/roleIndex/emails/<email>` yang
  ditulis aplikasi otomatis saat login / simpan akun (`syncRoleIndexUser`,
  `syncAllRoleIndex`). Doc id = email Auth dengan `.` diganti `_`
  (`roleIndexDocId()`), karena RTDB melarang `.` pada key.
- Permission disimpan sebagai map `permission_underscore: true` (bukan array
  `a.b`) karena RTDB tidak punya `hasAny`/array-contains.
- `roleIndex/emails/_locked` mengunci bootstrap: hanya permission yang berlaku
  setelah Super Admin pertama sinkron.
- Self-service roleIndex: user boleh menulis ulang doc `roleIndex` miliknya
  sendiri (email Auth == doc id) selama role non-privileged dan `perms` tidak
  memuat permission manage — menjaga user tetap bisa sync setelah `authKey`
  berotasi tanpa membuka eskalasi privilege. Validasi memakai `newData` (bukan
  `data` lama) agar update tidak bisa menambah permission. Selain itu user
  boleh MEMBUAT doc roleIndex untuk email Auth-nya sendiri (`!data.exists()`)
  dengan syarat: `newData.userId` menunjuk doc `users` yang ada, role
  non-privileged, tanpa permission manage, dan `auth.token.email` cocok
  persis dengan format `authEmailFor` (`u-<userId>[-<authKey>]@pkek.paguyuban`,
  authKey dibaca dari doc `users`) — menutup kasus doc roleIndex yatim setelah
  rotasi `authKey` tanpa membuka pendaftaran palsu.
- Reads dibatasi per slice: mis. `anggota` butuh `members_view`,
  `iuranPayments` butuh `finance_view_all`/`finance_view_own`,
  `kasPengeluaran`/`financialTransactions` butuh `finance_view_all`,
  `kegiatanTriwulan`/`anjangsana` butuh `events_view`, `arisan` butuh
  `arisan_view`, `silsilah` butuh `genealogy_view`, `auditLog` butuh
  `audit_view`. Slice `settings`/`arisan`/`silsilah`/`public` write dibatasi
  per permission (`settings_manage`, `arisan_manage`, `genealogy_*`,
  `privacy_manage`).
- **Pengecualian**: slice `userDirectory` (daftar user + `passHash` + `authKey`)
  boleh dibaca sesi `auth != null` termasuk Anonymous — agar login di browser
  baru (localStorage kosong) atau basi (password baru diganti admin) bisa
  menemukan akun dan memverifikasi password terbaru lewat `pullLoginDirectory()`
  + fallback `loginWith` sebelum email Auth aktif. Konsekuensinya hash password
  terbaca tanpa login — setara dengan slice `users` yang sudah terbaca semua
  akun login, jadi gunakan password yang kuat.
- Writes `users`/`userDirectory` dibatasi: role `admin`/`superadmin` hanya bisa
  ditulis Super Admin. Pengecualian self-service: user boleh menulis doc
  `users`/`userDirectory` miliknya sendiri (email Auth == `u-<docId>[-<authKey>]`
  dengan authKey dari data lama) selama field privilege (`id`, `username`,
  `nama`, `role`, `active`, `silsilahId`, `perms`) tidak berubah — dipakai
  saat anggota mengganti password sendiri agar hash baru tersinkron ke semua
  perangkat.

### Deploy rules

> Setiap perubahan `database.rules.json` dicatat di
> `database.rules.changelog.md` (tanggal/jam/editor) — cek tabel terakhir untuk
> memastikan versi yang di-publish sesuai.

1. Firebase Console → project `pkek2-2027` → **Realtime Database → Rules**.
2. Paste isi `database.rules.json` → **Publish**.
3. Login sebagai Super Admin (`admin`/`admin123` atau akun superadmin lain) —
   aplikasi otomatis menulis `roleIndex` semua pengguna + `_locked`.
4. Uji: login sebagai Member → coba edit data langsung di RTDB console →
   harus ditolak `Permission denied`.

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
- RTDB rules tidak mendukung functions, `hasAny`, maupun query filtering
  per-dokumen (beda dengan rules database dokumen pada umumnya). Karena itu
  dokumen unit disimpan di path terpisah `paguyuban_v2/_u/<slice>/<sub>/<id>`
  dan permission dicek lewat `root.child(...)` inline.
- Kompromi keamanan yang diketahui: `iuranPayments` untuk `finance.view_own`
  tetap membaca SELURUH koleksi items (rules RTDB tidak bisa filter query);
  `kegiatanTriwulan` mengizinkan `events.view` menulis doc (untuk RSVP) — lebih
  longgar dibanding pembatasan diff per-field.
