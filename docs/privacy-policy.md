# Kebijakan Privasi BilangAja

**Versi:** 1.0 (draf MVP)
**Berlaku:** 10 Desember 2026
**URL publik:** https://kiralnevan.github.io/bilangaja/privacy-policy.html
**Status:** Draf untuk closed testing. Wajib ditinjau ahli hukum dan
diperbarui sebelum rilis publik.

> Ganti `[NAMA BADAN USAHA]`, `[ALAMAT]`, dan `[EMAIL PRIVASI]` sebelum
> publikasi. Merek produk: **BilangAja** (domain bilangaja.com, maskot Aja).

## 1. Ringkasan

BilangAja (bilangaja.com) adalah aplikasi pencatat keuangan yang bekerja di HP kamu. Data
transaksi disimpan secara lokal di perangkat. Saat kamu memakai akun
tertaut dan online, data disinkronkan ke server agar bisa dipakai di
perangkat lain. Teks catatan hanya dikirim ke penyedia AI pihak ketiga
setelah kamu memberi persetujuan eksplisit.

Nominal rupiah selalu dihitung oleh aplikasi di HP, bukan oleh AI.

## 2. Data yang kami kumpulkan

### 2.1 Data akun

- ID akun anonim dari Supabase, atau email/akun Google jika kamu
  menautkan akun.
- Preferensi profil: nada bicara, zona waktu, tanggal gajian, dan waktu
  persetujuan AI.
- Pengaturan lokal di HP: status onboarding, jam pengingat, PIN kunci
  aplikasi (hanya hash), dan preferensi widget.

Kami tidak meminta nama lengkap, nomor HP, atau alamat.

### 2.2 Data keuangan

- Nominal, jenis (pemasukan/pengeluaran), catatan singkat, teks asli
  catatan (maksimal 500 karakter), kategori, dompet, dan waktu transaksi.
- Kategori, dompet, dan aturan merchant yang kamu buat atau ubah.

Data ini disimpan di SQLite di HP. Untuk akun tertaut yang online, data
disalin ke server Supabase dengan Row Level Security sehingga hanya akun
kamu yang bisa membacanya.

### 2.3 Data teknis dan diagnostik

- Metadata operasional server: fungsi yang dipanggil, versi prompt,
  model, jumlah token, latensi, dan status berhasil/gagal. Log ini tidak
  memuat teks catatan atau nominal.
- Crash report (Sentry) dan event produk non-sensitif (PostHog) jika
  layanan tersebut diaktifkan. Event tidak memuat teks, nominal, email,
  atau nomor HP.
- Log akses standar dari penyedia hosting (alamat IP, waktu, status HTTP).

## 3. Pemrosesan oleh penyedia AI

Saat kamu memberi izin **Kategori otomatis dengan AI**, aplikasi mengirim:

- teks catatan yang kamu tulis (bisa berisi nominal yang kamu ketik),
- nama kategori dan dompet yang tersedia,
- waktu saat catatan dibuat.

Kami tidak mengirim nama, email, nomor HP, PIN, atau riwayat transaksi
lain. Nominal tetap dihitung oleh parser di HP; AI hanya membantu memilih
kategori.

Penyedia AI memproses data sesuai kebijakan mereka sendiri. Untuk
pengujian internal/MVP, permintaan dapat melalui gateway OpenCode Go.
Sebelum rilis publik, nama penyedia produksi akan dicantumkan di halaman
ini dan di aplikasi. Kami memilih penyedia yang kontraknya melarang
penggunaan data pelanggan untuk melatih model, dan akan meninjau ulang
sebelum rilis.

Kamu bisa mencabut izin kapan saja di **Profil → Privasi dan AI**. Setelah
dicabut, catatan baru disimpan lokal dan ditandai "Perlu dicek"; teks yang
belum terkirim tidak dikirim ke AI. Catatan yang sudah diproses sebelumnya
tetap tersimpan sampai kamu menghapusnya.

## 4. Dasar pemrosesan dan persetujuan

Kami memproses data untuk:

- menyediakan fitur pencatatan dan ringkasan yang kamu minta,
- menyinkronkan data antarperangkat milik akun yang sama,
- menjaga keamanan dan mencegah penyalahgunaan,
- memenuhi kewajiban hukum.

Pemrosesan teks oleh penyedia AI memakai persetujuan eksplisit (opt-in).
Menolak persetujuan tidak menghalangi pencatatan lokal.

## 5. Penyimpanan dan retensi

- **Di HP:** data tetap ada sampai kamu menghapus transaksi, menghapus
  akun, atau menghapus data aplikasi.
- **Di server:** data akun dan transaksi disimpan selama akun aktif.
  Menghapus akun menghapus baris `auth.users` dan seluruh data turunan
  melalui `on delete cascade`, serta berkas di Storage.
- **Log:** metadata operasional disimpan terbatas untuk keperluan
  debugging dan keamanan, tanpa teks atau nominal.
- **Cadangan:** penyedia hosting dapat menyimpan cadangan terenkripsi
  untuk periode terbatas sesuai kebijakan mereka.

## 6. Berbagi data

Kami tidak menjual data pribadi. Data hanya dibagikan kepada:

- **Supabase** — hosting database, autentikasi, dan Storage.
- **Penyedia AI** — hanya teks dan daftar kategori/dompet setelah izin.
- **Sentry/PostHog** — crash dan event non-sensitif, jika diaktifkan.
- **Otoritas hukum** — jika diwajibkan peraturan yang berlaku.

## 7. Keamanan

- Row Level Security di semua tabel; setiap akun hanya bisa mengakses
  datanya sendiri.
- `service_role` hanya dipakai di Edge Function, tidak pernah di aplikasi.
- Transportasi HTTPS; build rilis melarang HTTP polos.
- PIN aplikasi disimpan sebagai hash di perangkat dan tidak dikirim ke
  server.
- Akses ke akun dan data dibatasi oleh sesi Supabase.

Tidak ada sistem yang 100% aman. Jika menemukan masalah keamanan,
hubungi `[EMAIL PRIVASI]`.

## 8. Hak kamu

Sesuai UU Pelindungan Data Pribadi (UU No. 27 Tahun 2022), kamu berhak:

- mengetahui dan mengakses data yang kami simpan,
- memperbaiki data yang tidak akurat,
- meminta ekspor data (fitur ekspor tersedia di V1.2),
- mencabut persetujuan AI kapan saja,
- menghapus akun dan seluruh data terkait,
- mengajukan keluhan kepada kami atau otoritas perlindungan data.

**Cara menghapus akun:** buka **Profil → Hapus akun dan semua data**,
ketik `HAPUS`, lalu konfirmasi. Proses ini menghapus akun server, seluruh
baris data turunan, berkas Storage, dan data lokal di HP.

## 9. Anak dan remaja

Aplikasi ditujukan untuk pengguna berusia 13 tahun ke atas. Jika kamu di
bawah 13 tahun, jangan gunakan aplikasi tanpa izin orang tua/wali.
[Verifikasi batas usia dengan kebijakan produk dan Play Store sebelum
rilis.]

## 10. Perubahan kebijakan

Perubahan material akan diumumkan di aplikasi sebelum berlaku. Versi
terbaru selalu tersedia di halaman ini dengan tanggal berlaku.

## 11. Kontak

- Produk: `[NAMA PRODUK]`
- Badan usaha: `[NAMA BADAN USAHA]`
- Alamat: `[ALAMAT]`
- Email privasi: `[EMAIL PRIVASI]`

## 12. Catatan hukum

Dokumen ini adalah draf teknis, bukan nasihat hukum. Sebelum rilis publik,
lakukan peninjauan oleh ahli hukum Indonesia untuk memastikan kepatuhan
UU PDP, Peraturan Pemerintah terkait, dan kebijakan Google Play. Tandai
bagian yang perlu dilengkapi: identitas badan usaha, dasar hukum
pemrosesan, masa retensi pasti, transfer data lintas negara, dan daftar
penyedia AI produksi.
