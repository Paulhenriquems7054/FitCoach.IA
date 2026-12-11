# GIFs no desenvolvimento local

## Por que “GIF não disponível” no `localhost`?

A pasta `public/GIFS/` no repositório usa **Git LFS**. Após `git clone`, muitos arquivos são só **ponteiros** (~130 bytes), não imagens. O navegador não consegue exibir isso.

Na **Vercel**, os GIFs vêm do **CDN (Cloudflare R2)** via `VITE_GIF_CDN_URL`.

## Onde ficam os GIFs no Cloudflare R2

| O que é | URL | Usar no app? |
|--------|-----|----------------|
| **Painel / API S3** (upload, wrangler, AWS CLI) | `https://catalog.cloudflarestorage.com/d84975262bae332fdb2078c4d6966321/fitcoach-gifs` | **Não** — retorna **401** no navegador sem credenciais |
| **Acesso público** (imagens no site) | `https://pub-be71add17115442eb45d8f0c1308bb06.r2.dev` | **Sim** → `VITE_GIF_CDN_URL` |

Bucket: **`fitcoach-gifs`**. No CDN os arquivos estão **sem** prefixo `GIFS/` (ex.: `Abdomen/Abdominais.gif`). O código em `gifUrlService` já remove `GIFS/` ao montar a URL do R2.

Painel R2: [fitcoach-gifs no Cloudflare](https://dash.cloudflare.com/d84975262bae332fdb2078c4d6966321/r2/default/buckets/fitcoach-gifs) → **Settings → Public access** → domínio `*.r2.dev`.

## Solução A — CDN no `.env.local` (rápido, igual produção)

1. Use a URL **`pub-….r2.dev`**, não a URL `catalog.cloudflarestorage.com`.
2. Em `.env.local`:
   ```bash
   VITE_GIF_CDN_URL=https://pub-be71add17115442eb45d8f0c1308bb06.r2.dev
   ```
3. Reinicie `npm run dev`.

Com CDN definido, o dev usa o R2 automaticamente (mesmo sem `VITE_GIF_TRY_CDN_FIRST`).

## Solução B — Baixar os GIFs reais (LFS)

Requer [Git LFS](https://git-lfs.com/) instalado:

```bash
npm run gifs:pull
```

Isso baixa ~1,4 GB em `public/GIFS/`. Depois os arquivos locais funcionam sem CDN.

## Verificar

Abra no navegador — deve ser uma imagem grande, não texto `version https://git-lfs...`:

`http://localhost:3000/GIFS/Abdomen/Abdominais.gif`