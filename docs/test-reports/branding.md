# Verifikasi Rebranding — BilangAja

**Tanggal:** 2026-12-10
**Lingkungan:** Flutter 3.44.0, Android compileSdk 36, Infinix X678B (review visual pending)
**Branch:** `feat/branding-bilangaja`

## Cakupan

- Merek: **BilangAja** (domain bilangaja.com), maskot **Aja**, tagline "Bilang aja, nanti dicatat."
- Palet glassy: gradien langit/lilac/persik, koin, mint, persik, tinta.
- Nunito (OFL) sebagai font aplikasi; wordmark memakai teks + titik koin.
- Aset maskot transparan (6 pose), logo, ikon Android adaptif, ikon iOS,
  splash gradient, widget pastel, ikon notifikasi putih.
- `GlassCard`, `GradientBackground`, `GlassEffectsScope`, mode hemat kaca.
- Layar capture dirombak: kartu total "Hari ini" + composer kaca di bawah.
- Onboarding, ringkasan, transaksi, profil, sheet, dan dialog ikut tema baru.
- Identitas platform: `applicationId` `com.bilangaja.app`
  (dev `.dev`), scheme `bilangaja://`, label "BilangAja".

## Hasil Otomatis

| Area | Hasil | Bukti |
|---|---|---|
| Flutter analyze | Lulus | No issues found |
| Flutter test | Lulus | 185 tests passed |
| Build APK debug | Lulus | `app-dev-debug.apk` |
| Build AAB release | Lulus | `app-prod-release.aab` (signed release key) |
| Obfuscate + symbols | Lulus | `app/build/symbols/*.symbols` |
| Signing | Lulus | `jarsigner -verify` → jar verified |
| Identitas APK debug | Lulus | `com.bilangaja.app.dev`, label `BilangAja Dev` |
| Identitas APK release | Lulus | `com.bilangaja.app`, label `BilangAja` |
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

## Hasil Perangkat (Infinix X678B)

| Uji | Hasil | Bukti |
|---|---|---|
| Onboarding 1–3 | Lulus | maskot, CTA, tone, halaman panjang bisa discroll |
| Tampilan | Lulus | default Terang; pilih Gelap langsung berubah |
| Independen sistem | Lulus | app tetap Gelap saat HP diubah ke mode terang |
| Capture terang | Lulus | hero Rp25.000, kartu, composer, nav |
| Capture gelap | Lulus | gradien indigo, kaca tipis, teks terang |
| Ringkasan terang | Lulus | sisa bulan, kategori, top pengeluaran |
| Consent sheet | Lulus | maskot thinking, aksi koin, nav tertutup |
| Voice sheet | Lulus | root navigator, error manusiawi |
| Splash | Lulus | maskot penuh di latar lavender |
| Privasi dan AI | Lulus | maskot, switch, teks kontras |
| Deep link | Lulus | `bilangaja://capture?mode=voice` membuka voice sheet |
| Data capture | Lulus | `makan siang 25rb` → Makanan, Rp25.000 |

Screenshot: `docs/branding/previews/device_*.png`.

## Performa

- Cold start release setelah instal pertama: 4,45 dtk (shader cache dingin).
- Cold start berikutnya: **1,18–1,49 dtk** (target < 2 dtk).
- Query ringkasan 10.000 transaksi: **22 ms** (target < 100 ms).
- Scroll 200 kartu dan mode hemat kaca belum diukur terpisah.

## Sisa Manual

- [ ] Konfirmasi visual final dari pengguna.
- [ ] Uji widget baru `com.bilangaja.app.dev` di home screen.
- [ ] Cek kontras teks kecil di atas blob (WCAG AA).
- [ ] Screenshot store (phone) dan feature graphic.
- [ ] Pastikan ikon adaptif tidak terpotong di launcher Infinix.
- [ ] Ganti placeholder badan usaha/email/penyedia AI di kebijakan privasi.

## Dampak ke Pengguna Lama

- `applicationId` berubah → aplikasi dev lama (`id.kiral.catat.dev`) dan baru
  (`com.bilangaja.app.dev`) terpasang terpisah. Data lokal tidak otomatis
  pindah; ini build pra-rilis.
- Deep link lama `catat://` tidak berlaku; gunakan `bilangaja://`.
