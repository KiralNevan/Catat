# Beta Release — GitHub Pre-release

**Tanggal:** 2026-12-12
**Tag:** `v0.1.0-beta.1`
**URL:** https://github.com/KiralNevan/bilangaja/releases/tag/v0.1.0-beta.1

## Artefak

- APK: `bilangaja-0.1.0-beta.1.apk` (73,4 MB)
- Checksum: `bilangaja-0.1.0-beta.1.apk.sha256`
- Package: `com.bilangaja.app`
- Signer: `CN=bilangaja.com` (release key), APK Signature Scheme v2
- Certificate SHA-256:
  `8dd438518b7b33c76b88205104c6b5f710b5bc5dd75fbf2ebf94a8e2bc881191`
- File SHA-256:
  `d6c456fe14d42bd624c4bd2f4a956c1f58e4d91f86310986dca5f44414a8a66e`

## Konteks

- Play Console ($25 sekali bayar) **ditunda** atas keputusan pengguna.
- Distribusi gratis dipilih lewat **GitHub pre-release**.
- Backend produksi Supabase + Edge Functions sudah aktif dan diuji.
- App memakai publishable key; legacy anon/service_role sudah dimatikan
  dan legacy JWT secret sudah direvoke.

## Instalasi

1. Download APK dari release.
2. Izinkan install dari sumber tidak dikenal.
3. Uninstall versi BilangAja lain bila tanda tangannya berbeda.
4. Install dan buka.

## Insiden build

- Build release incremental sempat memakai snapshot Dart/AOT lama: aplikasi
  stuck di splash / “Gagal menyiapkan akun”, sementara build debug dan
  profile dengan backend yang sama berhasil.
- `flutter clean` + build ulang release memperbaiki; APK baru diuji di HP
  sampai layar onboarding dan menggantikan asset release.
- **Selalu `flutter clean` sebelum build AAB/APK rilis.**

## Batasan

- Bukan Play Store; tidak ada update otomatis.
- Bila nanti pindah ke Play Store dengan Play App Signing, tester mungkin
  perlu uninstall/reinstall.
- Uji install APK production di perangkat belum dilakukan karena adb
  terputus; verifikasi yang sudah ada: signature `apksigner`, checksum,
  dan endpoint produksi (auth/parse/delete) lulus.
- Repo di-rename dari `Catat` ke `bilangaja` (2026-12-18). URL privacy policy
  baru: https://kiralnevan.github.io/bilangaja/privacy-policy.html. APK
  beta.1 yang sudah terunduh masih menunjuk URL lama yang kini 404; build
  beta berikutnya wajib memakai `branding.dart` terbaru dan clean build.
