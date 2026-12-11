# Verifikasi UX Restructure — Profil, Settings, Footer

**Tanggal:** 2026-12-10
**Lingkungan:** Flutter 3.44.0, Android (Infinix X678B), build debug
`com.bilangaja.app.dev`
**Branch:** `feat/branding-bilangaja`

## Perubahan

- Footer 4 tujuan: **Bilang, Ringkasan, Dompet, Kategori**.
- Profil pindah ke kartu atas **Ringkasan** (akun anonim/tertaut + Tautkan).
- **Settings** halaman terpisah via gear di app bar; tanpa akun/dompet/kategori.
- **Dompet** dan **Kategori** jadi tab footer; aksi tambah ada di footer layar
  (FAB koin) dan terlihat saat daftar panjang.
- Kategori baru bisa ditambah (nama + pengeluaran/pemasukan) dan disinkronkan
  ke server lewat upsert kategori.
- FAB memakai aksen koin; footer tetap 4 label pada lebar 360 px.
- Voice sheet memakai satu tombol **Simpan**; transkrip langsung disimpan
  tanpa kembali menekan Simpan di layar Catat.

## Bukti Otomatis

| Area | Hasil | Bukti |
|---|---|---|
| Flutter analyze | Lulus | No issues found |
| Flutter test | Lulus | **192 tests passed** |
| Footer 360 px | Lulus | test `footer 4 tab tetap terbaca di layar 360 px` |
| Navigasi footer | Lulus | test membuka Dompet/Kategori dari footer |
| Ringkasan profil | Lulus | test kartu `Akun anonim` + `Tautkan` |
| Settings bersih | Lulus | test tidak memuat akun/dompet/kategori |
| Tambah kategori | Lulus | test `kategori baru bisa ditambah dari footer` |
| Tambah dompet | Lulus | test dompet yang ada |

## Bukti Perangkat

- Footer 4 tab tampil dan dapat ditekan.
- Ringkasan menampilkan `Akun anonim` + `Tautkan` di atas bulan.
- Settings menampilkan gear/back dan tidak memuat akun, Dompet, atau Kategori.
- Dompet: FAB **Tambah dompet** koin.
- Kategori: FAB **Tambah kategori** koin; kategori `Jajan` berhasil ditambah,
  tersimpan lokal, dan tersinkron (`sync_status=synced`).
- Tema gelap tetap aktif; pilihan Appearance tidak berubah.
- Widget **BilangAja** ditambahkan dari widget picker, total ikut berubah
  (`Rp65.900` → `Rp66.900` → `Rp70.900`), dan tap mic membuka sheet suara.
- Voice sheet: satu tap **Simpan** menutup sheet dan menyimpan transaksi.
  Guard baru mencegah sheet terbuka dua kali dari deep link widget; test
  regresi ditambahkan (`192 tests passed`).

Screenshot: `docs/branding/previews/device_ux_*.png` dan
`docs/branding/previews/device_widget.png`.

## Sisa

- Regression penuh app lock/widget/deep link di build rilis (masuk checklist
  Rilis MVP R1).
- Uji text scale 1.3x pada perangkat; test 360 px sudah lulus.
- Screenshot store untuk layout baru.
