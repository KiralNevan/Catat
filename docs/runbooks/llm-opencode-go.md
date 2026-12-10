# Runbook — OpenCode Go sebagai LLM

OpenCode Go menyediakan endpoint **OpenAI-compatible** yang bisa dipanggil dari Edge Function.

## 1. Ambil API key

1. Buka [OpenCode Console](https://opencode.ai/console).
2. Pastikan workspace punya langganan **Go** atau **Go Plus**.
3. **Account → Personal API keys → Add API key**.
4. Copy key `oc_sk_...` (hanya tampil sekali).

## 2. Isi `supabase/.env`

```env
LLM_BASE_URL=https://opencode.ai/inference/go/openai/v1
LLM_API_KEY=oc_sk_...
LLM_MODEL=deepseek-v4.1-flash
```

Model murah yang tersedia antara lain:

- `deepseek-v4.1-flash`
- `kimi-k3`
- `minimax-m3`
- `glm-5.3-flash`

Daftar model: `curl https://opencode.ai/inference/go/v1/models -H "Authorization: Bearer $LLM_API_KEY"`.

Catatan: **DeepSeek V4.1 Flash** membutuhkan setting **Global** di Console → Settings → Privacy → Regions. Kalau tidak, request bisa `403`.

## 3. Restart fungsi

```bash
supabase functions serve parse-transaction --no-verify-jwt --env-file supabase/.env
```

Edge function mengirim `x-opencode-session` otomatis (dari `client_id`) sesuai syarat Go.

## 4. Uji

```bash
$line = (supabase status -o env | Select-String '^ANON_KEY=').Line
$env:SUPABASE_ANON_KEY = $line.Substring($line.IndexOf('=') + 1).Trim('"')
deno run --allow-env --allow-net scripts/capture-smoke.ts
```

Hasil yang diharapkan: item `makan siang 25rb` punya kategori **Makanan** dan status `confirmed` (bukan `needs_review`).

Sudah diverifikasi pada 2026-12-09: OpenCode Go + `deepseek-v4.1-flash` menghasilkan kategori Makanan dan status confirmed. Prompt wajib memuat schema JSON eksplisit (lihat `supabase/functions/_shared/prompt.ts` versi `parse-v2`).

## 5. Catatan produksi

OpenCode Go dirancang untuk **coding agent**, dan traffic-nya dipantau untuk penyalahgunaan. Untuk aplikasi produksi, gunakan provider API biasa (Gemini Flash, GPT mini, Claude Haiku, dll.) dengan kebijakan data yang sesuai. Gunakan Go untuk pengujian lokal/benchmark selama mematuhi ketentuan layanan.
