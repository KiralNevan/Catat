# Audit Performa — Respons Catat, Backend, dan Aset

**Tanggal:** 2026-12-10
**Lingkungan:** Flutter 3.44.0, Supabase lokal, Android debug (Infinix X678B)
**Branch:** `feat/branding-bilangaja`

## Keluhan

Aplikasi terasa lemot, terutama setelah mencatat lewat suara dan saat membuka
Ringkasan. Istilah “lemot” bisa berasal dari tiga lapisan: tunggu jaringan,
render UI, atau dekode aset. Ketiganya diperiksa.

## Temuan

### 1. Simpan menunggu server (penyebab utama)

`CaptureController.submit` menunggu `sync.pushPending()` selesai sebelum
mengembalikan hasil. Pengukuran `parse-transaction` di Supabase lokal:

| Kasus | Waktu | Jalur |
|---|---|---|
| `makan siang 25rb` | 2.096 ms | LLM |
| `zzz 1000` | 299 ms | fallback `llm_unavailable` |

Artinya setiap simpan bisa tertahan ~2 detik hanya untuk menunggu LLM,
padahal baris lokal sudah tersimpan. Ini yang paling terasa setelah suara.

**Perbaikan:** baris lokal ditulis dulu, lalu `pushPending`/`pushEdits`
dijalankan di belakang (`unawaited`). UI langsung reset dan kartu muncul;
status `pending` berubah saat hasil server datang. Test controller diberi
`waitForSync()` agar tetap memverifikasi hasil akhir.

### 2. Backdrop blur saat scroll

Footer dan kartu Ringkasan memakai `BackdropFilter`. Beberapa lapisan blur
di dalam `ListView` mahal saat rasterisasi.

**Perbaikan:** blur dimatikan pada footer, kartu profil, kartu kategori, dan
kartu top expense. Kartu saldo utama tetap memakai blur sebagai aksen.

### 3. Aset tidak terpakai dan dekode gambar penuh

- `logo.png` (408 KB) masih dibundel padahal tidak dipakai di UI.
- `aja_cool.png` (110 KB) tidak dipakai pose mana pun.
- Mascot didekode pada resolusi penuh meski tampil 76–180 dp.

**Perbaikan:**
- `logo.png` dipindah ke `docs/branding/logo.png` (sumber, tidak dibundel).
- `aja_cool.png` dan enum `AjaPose.cool` dihapus.
- `AjaMascot` memakai `cacheWidth` = tinggi tampilan × DPR, dibatasi
  120–720 px.

| Metrik | Sebelum | Sesudah |
|---|---|---|
| Aset branding di APK | 1.884.010 B | 832.086 B |
| File branding | 7 | 5 |

Font Nunito tetap 529 KB (dipakai seluruh UI).

## Yang Sudah Diukur Sebelumnya

| Metrik | Hasil |
|---|---|
| Cold start | 1,18–1,49 dtk |
| Ringkasan 10.000 transaksi | 22 ms |
| `flutter analyze` | No issues found |
| `flutter test` | 191 tests passed |

## Verifikasi di Perangkat (2026-12-10)

HP Infinix X678B, build debug terbaru, mode gelap.

- Simpan teks: kartu `aqua 4rb` dan total `Rp70.900` sudah terlihat pada
  screenshot ~1,5 dtk setelah tap (termasuk overhead `screencap`). Status
  server masih `Memproses…`; lokal sudah selesai lebih dulu. Sebelum
  perbaikan, UI tertahan sampai `parse-transaction` selesai (~2,1 dtk).
- Simpan suara: transkrip di sheet → tap **Simpan** → sheet tertutup dan
  transaksi langsung masuk. Tidak perlu kembali ke layar Catat.
- Ditemukan dan diperbaiki: deep link widget masuk lewat dua jalur sehingga
  sheet suara bisa terbuka dua kali setelah simpan. Guard `_voiceSheetOpen`
  + test regresi `trigger suara ganda hanya membuka satu sheet`.
- Widget **BilangAja** ditambahkan dari widget picker, menampilkan total
  `Rp70.900`, dan ikut ter-update setelah transaksi baru. Tap mic membuka
  sheet suara.
- Pindah tab Ringkasan sempat menampilkan spinner ~300 ms karena
  `summaryProvider` memakai `autoDispose` dan memuat ulang tiap kunjungan.
  Sekarang ringkasan terakhir di-cache per bulan: saat data baru dimuat,
  angka lama langsung tampil tanpa spinner. Screenshot 250 ms setelah tap
  sudah menunjukkan konten lengkap.
- `flutter analyze` bersih; **215 tests passed**.

## Audit Lanjutan (2026-12-11)

Fokus: apa yang masih membuat aplikasi terasa lambat setelah fix simpan,
ringkasan, dan aset.

| Temuan | Dampak | Tindakan |
|---|---|---|
| APK yang diuji adalah **debug/JIT** | Paling besar; debug bisa 2–5× lebih lambat dari release | Siapkan build **profile/release** untuk uji rasa |
| Riwayat transaksi memakai `ListView(children: ...)` | Semua kartu (sampai 500) dibangun walau belum terlihat | Ganti ke `ListView.builder` + item datar; hanya viewport yang dibangun |
| `BackdropFilter` di kartu Catat dan hero Ringkasan | Rasterisasi blur saat scroll/frame | Blur dimatikan di kartu Catat, hero Ringkasan, profil, kategori, top expense |
| Cold start menunggu `ensureProfile` ke server | Bisa menggantung di splash saat server lambat/mati | Timeout 2 dtk + profil default aman (`free`, `Asia/Jakarta`); tone lokal tetap dipakai |
| `sync()` bisa jalan bersamaan dari shell, pull-to-refresh, dan capture | DB/network berebut, kerja ganda | Guard `_syncInFlight`; pemanggil kedua menunggu future yang sama |

**Hasil build profile AOT (layar terbuka):** cold start **1,27–1,55 dtk**
(TotalTime 1266/1307/1547 ms; 3 percobaan). Build debug sebelumnya sempat
memberi ~3,0 dtk, tetapi angka itu diukur saat layar terkunci sehingga
tidak dipakai sebagai baseline.

**Penting:** build profile incremental pernah memakai snapshot Dart lama
(UI transfer tidak muncul meski sumber sudah berubah). Setelah
`flutter clean` + build ulang, fitur muncul. Untuk build rilis, selalu
lakukan clean build agar snapshot tidak stale.

**Rekomendasi berikutnya (belum dikerjakan):**
- Ukur dan pakai build **profile/release** sebagai baseline rilis.
- Index SQLite untuk `transactions(occurred_at)` dan `client_id` bila data
  sudah puluhan ribu.
- Sync inkremental/deferred agar full sync tidak berbarengan dengan frame
  pertama.
- Pagination riwayat (mis. 50 per halaman) bila data sudah sangat banyak.

## Sisa

- Scroll 200 kartu di perangkat belum diukur (R4).
- Latensi LLM produksi perlu dipantau di Sentry/PostHog; UI tidak lagi
  menunggu, tetapi status `pending` tetap terlihat sampai server menjawab.
- Kunjungan pertama Ringkasan dalam satu sesi masih memuat tanpa cache;
  kunjungan berikutnya langsung menampilkan data terakhir.
- Kategori hasil LLM tetap perlu ditinjau; pengguna bisa mengoreksi satu tap.



