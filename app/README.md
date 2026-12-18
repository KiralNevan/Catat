# BilangAja — Aplikasi Android (codename `catat`)

Aplikasi Flutter untuk **BilangAja** (`bilangaja.com`), pencatat keuangan
offline-first yang menerima teks dan suara. Application ID rilis
`com.bilangaja.app`; flavor dev/staging memakai suffix `.dev`/`.staging`.

## Menjalankan

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Konfigurasi build memakai file di `env/` (`dev.json`, `staging.json`,
`prod.json`; file `*.local.json` berisi kunci lokal dan tidak di-commit):

```bash
flutter run --flavor dev --dart-define-from-file=env/dev.local.json
flutter build apk --release --flavor prod \
  --obfuscate --split-debug-info=build/symbols \
  --dart-define-from-file=env/prod.local.json
```

Build rilis wajib clean build (`flutter clean` dulu) agar snapshot AOT tidak
basi. Lihat [README utama](../README.md) dan
[runbook rilis](../docs/runbook-release.md).
