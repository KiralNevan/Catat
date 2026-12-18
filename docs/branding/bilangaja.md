# Identitas BilangAja

**Nama produk:** BilangAja
**Wordmark logo:** `bilangaja.com` (huruf kecil, titik koin kuning)
**Domain:** bilangaja.com (cadangan: bilangaja.id)
**Maskot:** Aja
**Tagline:** "Bilang aja, nanti dicatat."
**Judul Play Store:** "BilangAja: Catat Duit Suara" (27 karakter)
**Nama di ikon HP:** BilangAja
**Nada:** santai, tenang, tidak mengejar target. Pendek dan manusiawi.

## Palet

| Peran | Hex | Pemakaian |
|---|---|---|
| Langit | `#CFE8FF` | Awal gradien terang |
| Lilac mist | `#E6D9FF` | Tengah gradien |
| Persik mist | `#FFE3D6` | Akhir gradien |
| Indigo malam | `#1B1838` → `#2E2260` → `#4A2F6B` | Gradien gelap |
| Lilac | `#8B7CFF` | Aksen, chip, blob |
| Koin | `#FFD66B` | Aksi utama (mic, tombol), titik wordmark |
| Mint | `#5EDDB0` | Pemasukan |
| Persik | `#FF9E7A` | Peringatan lembut |
| Tinta | `#23213A` | Teks mode terang |

Warna teks sekunder: `#5B5675` (terang), `#D5CCE8` (gelap).
Hindari teks kecil di atas blob terang; target kontras minimal 4,5:1.

## Tipografi

- **Nunito** (OFL): 400 body, 600 label, 700 judul, 800 angka/wordmark.
- Judul 26–34 px, body 14–16 px, line-height 1.45–1.5.
- Tanpa eyebrow huruf kapital semua. Sentence case.

## Grid dan bentuk

- Grid 8 pt; margin layar 16–24 px.
- Kartu 20 px, input/bottom sheet 24–28 px, tombol berbentuk pil.
- Satu kartu hero per layar. Daftar panjang memakai permukaan semi-solid,
  bukan blur per baris.

## Resep kaca

1. `ClipRRect` → `BackdropFilter(sigma 16)` → kontainer putih 45% (terang)
   atau 9% (gelap), border putih 1 px, shadow lilac lembut.
2. Maksimal dua lapis kaca; aksi utama tetap solid (koin).
3. Blob 2–3 lingkaran besar di latar, blur 72 px, statis (hemat baterai).
4. **Mode hemat:** switch "Efek kaca" di Profil mematikan blur dan memakai
   semi-solid. Default aktif; tetap nyaman di HP lambat.

Implementasi: `core/widgets/glass_card.dart`, `gradient_background.dart`,
`core/theme/glass.dart`, `core/theme/app_theme.dart`, `core/theme/colors.dart`.

## Preview

- `docs/branding/previews/capture_light.png`
- `docs/branding/previews/capture_dark.png`
- `docs/branding/previews/summary_light.png`
- `docs/branding/previews/device_*.png` — screenshot Infinix X678B.

Dirender dari widget test dengan font dan maskot asli (390×844); screenshot
perangkat diambil dari build debug `com.bilangaja.app.dev`.

## Appearance

Pengaturan **Profil → Tampilan** memberi pilihan **Terang**, **Gelap**, dan
**Ikut sistem**. Default aplikasi adalah **Terang**, bukan mengikuti sistem;
pilihan disimpan di secure storage dan langsung mengubah tema tanpa restart.
Pilihan Gelap tetap gelap walaupun HP sedang mode terang.

## Aset

- `docs/branding/logo.png` — logo lengkap transparan (sumber, tidak dibundel).
- `app/assets/branding/aja_{wave,happy,thinking,sleepy,star}.png` —
  pose maskot transparan (hanya yang dipakai; `cool` dihapus).
- `app/assets/fonts/Nunito-*.ttf` + `OFL.txt`.
- Ikon Android adaptif: `res/drawable/ic_launcher_foreground.png`,
  `ic_launcher_background.png`, `res/mipmap-anydpi-v26/ic_launcher*.xml`.
- Ikon iOS: `ios/Runner/Assets.xcassets/AppIcon.appiconset`.
- Ikon Play Store: `docs/branding/icon-1024.png`.

## Identitas platform

- `applicationId`: `com.bilangaja.app` (dev: `.dev`, staging: `.staging`).
- Deep link: `bilangaja://capture`, `bilangaja://login-callback`.
- Label launcher: `BilangAja` (dev/staging diberi suffix).
- Widget Android: "Bilang aja" + tombol mic koin.
- Notifikasi: judul "Aja", ikon status putih `ic_stat_bilangaja`.

## Nada tulisan

| Situasi | Contoh |
|---|---|
| Tersimpan | "Udah masuk. Rp25.000." |
| Kategori ragu | "Ini nongkrong atau makanan, ya?" |
| Kosong | "Masih adem, belum ada catatan." |
| Error jaringan | "Sinyalnya lagi ngadat. Catatanmu aman di HP." |
| Pengingat | "Ada yang belum dicatat? Bilang aja." |

## Catatan rilis

- Store listing, screenshot, dan feature graphic belum dibuat.
- Kebijakan privasi: https://kiralnevan.github.io/bilangaja/privacy-policy.html
- Review hukum UU PDP dan penyedia AI produksi masih pending.
- iOS belum dikonfigurasi untuk deep link/auth; menyusul V1.2.
