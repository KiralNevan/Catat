# Verifikasi Rebranding — bilangaja.com

**Tanggal:** 2026-12-10
**Lingkungan:** Flutter 3.44.0, Android compileSdk 36, Infinix X678B (review visual pending)
**Branch:** `feat/branding-bilangaja`

## Cakupan

- Merek: **bilangaja.com**, maskot **Aja**, tagline "Bilang aja, nanti aku catat."
- Palet glassy: gradien langit/lilac/persik, koin, mint, persik, tinta.
- Nunito (OFL) sebagai font aplikasi; wordmark memakai teks + titik koin.
- Aset maskot transparan (6 pose), logo, ikon Android adaptif, ikon iOS,
  splash gradient, widget pastel, ikon notifikasi putih.
- `GlassCard`, `GradientBackground`, `GlassEffectsScope`, mode hemat kaca.
- Layar capture dirombak: kartu total "Hari ini" + composer kaca di bawah.
- Onboarding, ringkasan, transaksi, profil, sheet, dan dialog ikut tema baru.
- Identitas platform: `applicationId` `com.bilangaja.app`
  (dev `.dev`), scheme `bilangaja://`, label "bilangaja".

## Hasil Otomatis

| Area | Hasil | Bukti |
|---|---|---|
| Flutter analyze | Lulus | No issues found |
| Flutter test | Lulus | 185 tests passed |
| Build APK debug | Lulus | `app-dev-debug.apk` |
| Build AAB release | Lulus | `app-prod-release.aab` (signed release key) |
| Obfuscate + symbols | Lulus | `app/build/symbols/*.symbols` |
| Signing | Lulus | `jarsigner -verify` → jar verified |
| Identitas APK debug | Lulus | `com.bilangaja.app.dev`, label `bilangaja Dev` |
| Identitas APK release | Lulus | `com.bilangaja.app`, label `bilangaja` |
| Kotlin/Gradle | Lulus | hanya warning KGP `home_widget` (sudah ada sebelumnya) |

## Catatan Teknis

- Release key dibuat di `C:\Users\Kiral\.bilangaja\` (di luar repo):
  `bilangaja-release.jks` + `key.properties`. **Wajib dibackup**; jika hilang,
  update Play Store tidak bisa dilakukan.
- AAB berukuran ~70 MB karena menyertakan metadata simbol native; ukuran unduh
  pengguna lebih kecil setelah Play split per ABI.
- `android:allowBackup="false"`, `fullBackupContent=false`,
  `usesCleartextTraffic=false`, dan data extraction rules ditambahkan.
- Font dibundel (Nunito 400/600/700/800) + lisensi OFL.
- Aset sumber pengguna disimpan di `docs/branding/icon-1024.png` dan
  `app/assets/branding/`.

## Sisa Manual

- [ ] Review visual di HP: onboarding, capture, summary, profil, dark mode.
- [ ] Uji performa kaca di HP mid-range; coba switch "Efek kaca" mati.
- [ ] Cek kontras teks kecil di atas blob (WCAG AA).
- [ ] Screenshot store (phone) dan feature graphic.
- [ ] Pastikan ikon adaptif tidak terpotong di launcher Infinix.
- [ ] Ganti placeholder badan usaha/email/penyedia AI di kebijakan privasi.

## Dampak ke Pengguna Lama

- `applicationId` berubah → aplikasi dev lama (`id.kiral.catat.dev`) dan baru
  (`com.bilangaja.app.dev`) terpasang terpisah. Data lokal tidak otomatis
  pindah; ini build pra-rilis.
- Deep link lama `catat://` tidak berlaku; gunakan `bilangaja://`.
