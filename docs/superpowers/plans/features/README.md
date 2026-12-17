# Plan per Fitur

Satu fitur = satu file. Kerjakan berurutan sesuai `docs/todos/`; jangan mulai fitur berikutnya sebelum gate fitur sekarang selesai.

## Aturan

- Urutan per fitur: **FE → BE → Validasi**.
- Setiap file memuat detail teknis: schema, API, UI, edge case, test, task checkbox, dan DoD.
- Tracker status ada di `docs/todos/{mvp,v1.1,v1.2}.md`; file plan tidak diubah statusnya setiap hari.
- Checklist verifikasi ada di `docs/CHECKLIST-VERIFIKASI.md`.

## MVP

Urutan eksekusi: F0 → F1 → F2 → F4 → F3 → F5 → F8 → F15 → F6 → F7 → F18.

| Fitur | Plan | Depends on |
|---|---|---|
| F0 Onboarding dan akun | [F0](mvp/F0-onboarding-dan-akun.md) | Fondasi |
| F1 Catat lewat teks | [F1](mvp/F1-catat-lewat-teks.md) | F0 |
| F2 Catat lewat suara | [F2](mvp/F2-catat-lewat-suara.md) | F1 |
| F4 Daftar transaksi dan koreksi | [F4](mvp/F4-daftar-transaksi-dan-koreksi.md) | F1 |
| F3 Kategori otomatis | [F3](mvp/F3-kategori-otomatis.md) | F1, F4 |
| F5 Ringkasan bulanan | [F5](mvp/F5-ringkasan-bulanan.md) | F4 |
| F8 Dompet dan pemasukan | [F8](mvp/F8-dompet-dan-pemasukan.md) | F1, F4 |
| F3/F8 Peningkatan LLM kategori & dompet | [F3-F8](mvp/F3-F8-peningkatan-llm-kategori-dompet.md) | F3, F8 |
| F15 Kunci aplikasi | [F15](mvp/F15-kunci-aplikasi.md) | F0 |
| F6 Widget dan shortcut | [F6](mvp/F6-widget-dan-shortcut.md) | F1, F15 |
| F7 Pengingat harian | [F7](mvp/F7-pengingat-harian.md) | F1 |
| F18 Hapus akun dan privasi | [F18](mvp/F18-hapus-akun-dan-privasi.md) | F0, F1 |

Fondasi dan hardening tetap di [MVP phase plan](../2026-12-09-pencatat-keuangan-llm-mvp.md).

## V1.1

Urutan eksekusi: F9 → F10 → F17 → F19.

| Fitur | Plan | Depends on |
|---|---|---|
| F9 Anggaran per kategori | [F9](v1.1/F9-anggaran-per-kategori.md) | F5 |
| F10 Transaksi berulang | [F10](v1.1/F10-transaksi-berulang.md) | F1, F4 |
| F17 Langganan premium | [F17](v1.1/F17-langganan-premium.md) | F0 |
| F19 Streak, lencana, rekap | [F19](v1.1/F19-streak-lencana-dan-rekap.md) | F4, F5 |

Migrasi dan rilis tetap di [V1.1 phase plan](../2026-12-09-pencatat-keuangan-llm-v1.1.md).

## V1.2

Urutan eksekusi: F11 → F12 → F13 → F14 → F16 → iOS.

| Fitur | Plan | Depends on |
|---|---|---|
| F11 Tanya jawab data | [F11](v1.2/F11-tanya-jawab-data.md) | F4, F5, F17 |
| F12 Insight mingguan | [F12](v1.2/F12-insight-mingguan.md) | F5, F17 |
| F13 Scan struk | [F13](v1.2/F13-scan-struk.md) | F1, F4, F17 |
| F14 Ekspor data | [F14](v1.2/F14-ekspor-data.md) | F4, F5 |
| F16 Target tabungan | [F16](v1.2/F16-target-tabungan.md) | F4 |

Migrasi, iOS, dan rilis tetap di [V1.2 phase plan](../2026-12-09-pencatat-keuangan-llm-v1.2.md).

## Dokumen Terkait

- [Master plan](../2026-12-09-pencatat-keuangan-llm-master.md)
- [PRD](../../../../PRD-pencatat-keuangan-llm.md)
- [TODO MVP](../../../todos/mvp.md)
- [TODO V1.1](../../../todos/v1.1.md)
- [TODO V1.2](../../../todos/v1.2.md)
- [Checklist verifikasi](../../../CHECKLIST-VERIFIKASI.md)
