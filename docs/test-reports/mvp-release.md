# Rilis MVP — BilangAja

**Status:** 🟪 Persiapan (belum siap unggah)
**Tanggal:** 2026-12-10
**Versi:** 1.0.0+1

## Ringkasan

Seluruh fitur MVP selesai. Rebranding dan fondasi signing selesai; rilis
tertahan oleh konfigurasi produksi (Supabase cloud, LLM, Play Console) dan
review visual perangkat.

## Otomatis

| Area | Hasil | Bukti |
|---|---|---|
| Flutter analyze | ✅ | No issues found |
| Flutter test | ✅ | 185 passed |
| Deno fmt/lint | ✅ | 19 file |
| Deno test | ✅ | 59 passed |
| pgTAP | ✅ | 72 passed |
| Build APK debug | ✅ | `app-dev-debug.apk` |
| Build AAB release | ✅ | signed release key, obfuscate + symbols |
| Identitas paket | ✅ | `com.bilangaja.app` / `.dev` |
| Kebijakan privasi | ✅ | https://kiralnevan.github.io/bilangaja/privacy-policy.html |

## Perangkat

- [x] Review visual terang/gelap di HP (internal; konfirmasi pengguna pending).
- [x] Capture teks, voice sheet, summary, deep link, sheet consent di build debug.
- [x] Appearance: default Terang, pilih Gelap, tetap Gelap saat sistem terang.
- [ ] Edit, hapus, dompet, kunci, widget, pengingat di build branding baru.
- [ ] Hapus akun di build rilis.
- [ ] Offline → online tanpa duplikat.
- [ ] Dua perangkat sync.

## Performa (release, Infinix X678B)

- Cold start pertama setelah instal: 4,45 dtk (shader cache dingin).
- Cold start berikutnya: **1,18–1,49 dtk**.
- Ringkasan 10.000 transaksi: **22 ms**.
- Scroll 200 kartu: belum diukur.

## Blocker

1. `app/env/prod.local.json` belum berisi Supabase cloud + anon key.
2. Edge Function production belum deploy; secret LLM production belum diisi.
3. Play Console / akun penguji belum dikonfigurasi.
4. Review hukum kebijakan privasi + identitas badan usaha.
5. Screenshot store dan feature graphic belum dibuat.
6. HP pengujian terputus dari adb.

## Artefak

- Debug: `app/build/app/outputs/flutter-apk/app-dev-debug.apk`
- AAB: `app/build/app/outputs/bundle/prodRelease/app-prod-release.aab`
  (jangan unggah sebelum env produksi diisi)
- Simbol: `app/build/symbols/`
- Keystore: `~/.bilangaja/bilangaja-release.jks` (backup wajib)
