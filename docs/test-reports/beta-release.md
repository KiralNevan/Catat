# Beta Release — GitHub Pre-release

**Tanggal:** 2026-12-12
**Tag:** `v0.1.0-beta.1`
**URL:** https://github.com/KiralNevan/Catat/releases/tag/v0.1.0-beta.1

## Artefak

- APK: `bilangaja-0.1.0-beta.1.apk` (73,4 MB)
- Checksum: `bilangaja-0.1.0-beta.1.apk.sha256`
- Package: `com.bilangaja.app`
- Signer: `CN=bilangaja.com` (release key), APK Signature Scheme v2
- Certificate SHA-256:
  `8dd438518b7b33c76b88205104c6b5f710b5bc5dd75fbf2ebf94a8e2bc881191`
- File SHA-256:
  `3b8d5f459fa54e853cd29ca41b38266be2ed165ca0e6c05ef4a0367a7a044c6f`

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

## Batasan

- Bukan Play Store; tidak ada update otomatis.
- Bila nanti pindah ke Play Store dengan Play App Signing, tester mungkin
  perlu uninstall/reinstall.
- Uji install APK production di perangkat belum dilakukan karena adb
  terputus; verifikasi yang sudah ada: signature `apksigner`, checksum,
  dan endpoint produksi (auth/parse/delete) lulus.
