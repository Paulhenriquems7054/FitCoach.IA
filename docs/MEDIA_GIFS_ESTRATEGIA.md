# Estratégia de mídia de exercícios — FitCoach vs openGym

Este guia ordena **três caminhos** (CDN, carregamento, catálogo openGym) do menor ao maior esforço e aponta para a documentação já existente.

---

## Recomendação resumida

| Prioridade | Ação | Esforço | Impacto em produção |
|------------|------|---------|---------------------|
| **1** | CDN/R2 + `VITE_GIF_CDN_URL` | Baixo (ops) | Alto — remove 404 no Vercel (~1,4 GB fora do deploy) |
| **2** | Um componente com fallback CDN em todas as telas | Baixo (código) | Alto — wellness/treino passa a usar R2 |
| **3** | Ajustes de carregamento (lazy, logs, CDN primeiro em prod) | Baixo–médio | Médio — menos tentativas falhas e menos ruído |
| **4** | Catálogo openGym no FitCoach | Alto | Médio — outro modelo de nomes/IDs + licença |

**Não misture os modelos de URL sem um adaptador:** FitCoach usa `/GIFS/...` ou `/gifs/...` por **nome de arquivo**; openGym usa `exercise-media/clip/<id>.mp4` por **ID numérico**.

---

## Fase 1 — Deploy CDN / Cloudflare R2 (manter GIFs atuais)

### Por quê

O bundle Vercel não comporta todos os GIFs. O app já suporta fallback via `services/gifUrlService.ts` e `VITE_GIF_CDN_URL`.

### Documentação

- Passo a passo R2: [`GUIA_R2_CLOUDFLARE.md`](./GUIA_R2_CLOUDFLARE.md)
- Visão geral e estrutura: [`CONFIGURAR_CDN_GIFS.md`](./CONFIGURAR_CDN_GIFS.md)
- CORS e estrutura **sem** prefixo `GIFS/` no bucket: [`ACOES_FINAIS_R2.md`](./ACOES_FINAIS_R2.md)

### Contrato do código (`getGifUrls`)

1. Tenta URL **local**: ex. `/GIFS/Abdomen/arquivo.gif` ou `/gifs/...` (conforme normalização).
2. Se falhar, monta CDN: `{VITE_GIF_CDN_URL}/{pastas}/{arquivo}` — o prefixo `GIFS/` é **removido** na URL do CDN (arquivos na raiz do bucket: `Abdomen/...`, `Peitoral/...`).

### Checklist produção

- [ ] Bucket com a mesma árvore de pastas que em `public/GIFS/` (com ou sem `GIFS/` no topo — alinhar com o que `getGifUrls` espera; hoje: **sem** `GIFS/` no R2).
- [ ] Domínio público R2 ou CloudFront configurado.
- [ ] CORS: `GET`, `HEAD` para `localhost:3000`, domínio Vercel e preview `*.vercel.app`.
- [ ] `VITE_GIF_CDN_URL` no Vercel (rebuild obrigatório — variável é de **build**).
- [ ] Teste direto no navegador: `https://<cdn>/Abdomen/<arquivo>.gif`.
- [ ] Teste no app: biblioteca e treino wellness; no console, fallback CDN (`SimpleGifDisplay` / `GifLoader`).

### CDN primeiro em produção (implementado)

- `VITE_GIF_CDN_URL` + `VITE_GIF_TRY_CDN_FIRST=true` → em **build de produção**, `getGifUrls().primary` aponta para o CDN; se falhar, o componente tenta o caminho local.
- Dev local continua tentando `/gifs/` primeiro (a menos que configure CDN + flag).

### openGym híbrido (implementado)

| Variável | Função |
|----------|--------|
| `VITE_OPENGYM_MEDIA_ENABLED=true` | Ativa resolução nome → ID + player MP4 |
| `VITE_OPENGYM_CLIP_BASE` / `STILL_BASE` | Bases das URLs (default `/exercise-media/...`) |
| `npm run generate:opengym-map` | Regenera `public/data/openGymNameToId.json` (carregado sob demanda) |

UI unificada: `components/ui/ExerciseMediaDisplay.tsx` (biblioteca, wellness, cards).

Dev: plugin Vite `openGym-catalogue-media` serve `openGym-main/catalogue/media` em `/exercise-media/`.

---

## Fase 2 — Melhorar carregamento dos GIFs atuais (sem openGym)

### Situação no código

| Componente | CDN fallback | Onde |
|------------|--------------|------|
| `SimpleGifDisplay` | Sim (`getGifUrls`) | Biblioteca, cards, modal |
| `GifLoader` | Sim (após unificação) | Wellness (`WorkoutDayCard`) |

### Boas práticas já adotadas / a reforçar

- `loading="lazy"` e `decoding="async"` nas imagens.
- `normalizeGifPath` em `exerciseGifService.ts` — nomes com acento/espaço → `/gifs/...` minúsculo; dev Vite também aceita `/GIFS/` (case).
- Resolver exercício: `getExerciseGif(nome)` — cache + fuzzy match; independente de IA.

### Melhorias sugeridas (incrementais)

1. **Unificar exibição** — um único componente com CDN (`GifLoader` ou `SimpleGifDisplay`), sem logs verbosos em produção.
2. **Prefetch leve** — só GIFs expandidos no wellness (já há `preloadedGifs` no card).
3. **Service Worker** (opcional) — cache de origem CDN para revisitas; openGym faz isso em `openGym-main/frontend/public/sw.js` para `/exercise-media/`.
4. **Formato** — conversão gradual de GIF → WebP animado ou MP4 loop reduz banda; exige novo player (como `Media.jsx` no openGym), não só `<img>`.

---

## Fase 3 — Reutilizar catálogo openGym no FitCoach

Subprojeto: `openGym-main/`. **Não faz parte do build Vite principal** do FitCoach hoje.

### O que o openGym oferece

- Metadados: `openGym-main/catalogue/exercises/<id>.json` (+ `i18n/pt` etc.).
- Mídia 180px: `catalogue/media/still/<id>.webp`, `catalogue/media/clip/<id>.mp4`.
- URLs: `VITE_IMG_BASE` / `VITE_GIF_BASE` (build-time), defaults `exercise-media/still/` e `exercise-media/clip/`.
- UI: vídeo em loop para clipes MP4 (`frontend/src/components/Media.jsx`).

### Licença e escopo

A mídia do catálogo openGym é **Gym Visual** (não AGPL). No repositório self-host entram clips **180px**. Resoluções maiores existem só nos apps oficiais openGym. Ler `openGym-main/catalogue/README.md` e `NOTICE.md` antes de redistribuir em produção comercial.

### Abordagens de integração

#### A) Só metadados (sem trocar GIFs)

- Importar nomes EN/PT e grupos musculares para enriquecer biblioteca FitCoach.
- Manter `getExerciseGif` para animação.
- Esforço: script que gera mapa `openGymId → nome PT` opcional em `constants/`.

#### B) Híbrido (recomendado se quiser MP4 180px)

1. Servir `openGym-main/catalogue/media` em produção como `/exercise-media/` (R2 ou nginx), mesmo padrão do openGym.
2. Criar `services/openGymMediaService.ts`:
   - `clipUrl(openGymId: string)` → `${VITE_OPENGYM_CLIP_BASE}0025.mp4`
   - `stillUrl(openGymId)` → webp
3. Tabela de de-para **`fitcoachExerciseKey → openGymId`** (CSV/JSON versionado), construída por script (fuzzy nome EN + revisão manual dos TOP N exercícios).
4. Em `ExerciseCard`: se houver `openGymId`, renderizar `<video loop muted playsInline>`; senão, fallback `getExerciseGif`.

#### C) Substituir biblioteca inteira pelo catálogo openGym

- Trocar fonte de verdade de exercícios para IDs openGym.
- Impacto em planos IA, IndexedDB, nomes em português dos treinos atuais — **projeto grande**; só faz sentido com produto alinhado ao vocabulário EN/normalizado do openGym.

### Dev local (espelhar openGym)

No `vite.config.ts` do FitCoach, middleware opcional (como em `openGym-main/frontend/vite.config.js`):

- `/exercise-media/still/` → `openGym-main/catalogue/media/still/`
- `/exercise-media/clip/` → `openGym-main/catalogue/media/clip/`

Variáveis sugeridas em `env.example` (quando implementar fase B):

```bash
# VITE_OPENGYM_CLIP_BASE=https://<cdn>/exercise-media/clip/
# VITE_OPENGYM_STILL_BASE=https://<cdn>/exercise-media/still/
```

### O que **não** fazer de início

- Copiar só a pasta `media/` sem IDs no app — os treinos FitCoach não sabem qual `0025` usar.
- Assumir que GIFs em `public/GIFS/` correspondem 1:1 aos IDs openGym — são acervos diferentes.

---

## Diagrama de decisão

```mermaid
flowchart TD
  A[Precisa corrigir Vercel 404?] -->|Sim| B[CDN R2 + VITE_GIF_CDN_URL]
  B --> C[Componente único com fallback CDN]
  C --> D{Quer MP4 menor e catálogo estruturado?}
  D -->|Não agora| E[Manter getExerciseGif + GIFs/R2]
  D -->|Sim| F[De-para nome → openGymId + exercise-media no CDN]
  F --> G[Player vídeo para matched IDs]
  G --> H[Fallback GIF para o resto]
```

---

## Referência cruzada openGym

| Tópico | Arquivo openGym |
|--------|------------------|
| Catálogo | `catalogue/README.md` |
| `gifSrc` / `imgSrc` | `frontend/src/lib/exercises.js` |
| Mídia na UI | `frontend/src/components/Media.jsx` |
| Self-host mídia | `docs/SELF_HOSTING.md` |
| Dev middleware | `frontend/vite.config.js` |

## Referência FitCoach

| Tópico | Arquivo |
|--------|---------|
| Resolução por nome | `services/exerciseGifService.ts` |
| URLs CDN | `services/gifUrlService.ts` |
| Dev `/GIFS/` | `vite.config.ts` |
| Env | `env.example` → `VITE_GIF_CDN_URL` |

---

**Última atualização:** documento criado para consolidar CDN, performance e integração openGym sem substituir guias operacionais existentes.