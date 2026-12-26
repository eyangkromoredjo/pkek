# Changelog `database.rules.json`

Setiap perubahan rules WAJIB dicatat di sini: tanggal, jam, editor, dan isi
perubahan. Berguna untuk memastikan versi yang di-publish di Firebase Console
sama dengan file di repo (bandingkan isi baris `".write"` roleIndex).

| Tanggal | Jam | Editor | Perubahan |
|---|---|---|---|
| 2026-12-26 | 15:58 | Devin | RoleIndex `$email/.write`: (1) clause self-write existing kini memvalidasi `newData` (bukan `data` lama) — menutup celah menambah permission manage lewat update; (2) TAMBAH clause self-create (`!data.exists()`): user boleh membuat doc roleIndex untuk email Auth-nya sendiri bila `newData.userId` menunjuk doc `users` valid, role non-privileged, tanpa permission manage, dan `auth.token.email` cocok persis format `authEmailFor` (`u-<userId>[-<authKey>]@pkek.paguyuban`). Menutup doc roleIndex yatim setelah rotasi `authKey` (penyebab `permission_denied` + user ditendang ke login). |
