# FASE 037 — Implementação da identidade visual esportiva e shell de autenticação

**Data:** 2025-12-02  
**Base:** `docs/audits/FASE_036_AUDITORIA_VISUAL_FITCOACH.md`  
**Escopo:** Fundação visual + landing + login (sem alteração de negócio, auth, Supabase Hosted)

---

## 1. Resumo executivo

Implementada a **fundação de tokens CSS semânticos** (claro/escuro), shell visual compartilhado (`auth-shell`, `auth-panel`, `auth-field`), correção **P0** do rótulo de login (**E-mail ou usuário**), alinhamento de **PWA/meta** ao posicionamento de treino, refinamento visual da **Landing Page** e **LoginPage**, e simplificação do **Button** primary (sem gradiente pesado).

**ThemeContext** e **GymBrandingProvider** preservados. Nenhuma alteração em serviços, SQL, Hosted, billing ou fluxos Supabase.

---

## 2. Arquitetura visual utilizada

- Tailwind 3 + variáveis CSS em `index.css`.
- `darkMode: 'class'` inalterado.
- `--gym-primary` / `--gym-secondary` continuam como fonte de marca; tokens `--background`, `--surface`, etc. complementam sem substituir white-label.
- Classes utilitárias de entrada: `.auth-shell`, `.auth-panel`, `.auth-field`.

---

## 3. Tokens criados ou modificados

| Token | Claro | Escuro |
|-------|-------|--------|
| `--background` | `#f8fafc` | `#101b2d` |
| `--foreground` | `#101b2d` | `#e2e8f0` |
| `--surface` | `#ffffff` | `#17263b` |
| `--surface-elevated` | `#ffffff` | `#1e2a40` |
| `--muted` | `#f1f5f9` | `#17263b` |
| `--muted-foreground` | `#64748b` | `#94a3b8` |
| `--border` | `#e2e8f0` | `#2a3a52` |
| `--primary` | `var(--gym-primary)` | idem |
| `--focus-ring` | `var(--gym-primary)` | idem |
| `--shadow-elevated` | sombra suave | sombra escura |
| Defaults `--gym-primary` | `#10b981` | `#10b981` |

---

## 4–7. Paleta, tipografia, temas

- **Paleta:** alinhada à referência Fase 037 (#101B2D, #17263B, #10B981, #059669).
- **Tipografia:** Inter (existente); títulos landing/login com `font-bold tracking-tight` (removido `font-serif` na landing).
- **Tema claro:** fundos neutros, superfícies brancas, texto escuro.
- **Tema escuro:** azul-marinho profundo, superfícies em camadas, texto claro.
- **Alternância:** `ThemeContext` intacto; toggles reposicionados (header landing, bloco login).

---

## 8. Integração ThemeContext / GymBrandingProvider

- Persistência `theme_setting` via IndexedDB — **inalterada**.
- `GymBrandingProvider` continua injetando `--gym-primary` e shades Tailwind — **inalterado**.
- Tokens semânticos convivem com overrides de academia.

---

## 9. Metadados e PWA

| Arquivo | Alteração |
|---------|-----------|
| `index.html` | `lang=pt-BR`; description treino; viewport sem bloqueio de zoom |
| `public/manifest.json` | description alinhada ao treino |
| `index.html` title | já era treino — mantido |

Removida referência **Coach Nutricional** na meta description.

---

## 10. Landing Page

- Fundo `auth-shell`; hero com `auth-panel`.
- Copy esportivo profissional; removidas badges decorativas “Saudável/Premium”.
- Tema toggle no header.
- Slider preservado; shimmer suavizado + `motion-reduce`; botão **Entrar agora** (`handleSliderComplete` → `#/login`).
- Cores hardcoded `#1A4D2E` reduzidas no hero (slider usa `primary-*`).

---

## 11. Login

- Removidos logo de fundo e logo duplicado no card; **um** `Logo` no topo.
- Rótulo: **E-mail ou usuário ***; placeholder conforme especificação.
- `id`, `name`, `onSubmit`, Supabase e normalização — **inalterados**.
- Shell `auth-shell` / tokens; card com sombra sem hover agressivo.
- Link recuperação: `KeyIcon` em vez de emoji.
- Modal cadastro: logo redundante removido.

---

## 12–14. Cadastro, recuperação, responsividade

- Modais e formulários de cadastro/convite: **lógica intacta**; herdam tokens via classes globais onde aplicável.
- Recuperação de senha: título/link sem emoji; mecanismo `resetPassword` / `usernameExists` **inalterado**.
- Mobile: `auth-field` min-height 44px; padding responsivo mantido; `touch-manipulation` no Button.

---

## 15. Acessibilidade

- Focus ring via `--focus-ring` (verde marca).
- Labels associados (`htmlFor`) preservados/corrigidos no login.
- `prefers-reduced-motion` desativa animações utilitárias globais.
- Zoom permitido no viewport.

---

## 16. Arquivos criados

- `docs/audits/FASE_037_IMPLEMENTACAO_IDENTIDADE_VISUAL.md` (este relatório).

---

## 17. Arquivos modificados

| Arquivo |
|---------|
| `index.css` |
| `index.html` |
| `tailwind.config.js` |
| `public/manifest.json` |
| `components/ui/Button.tsx` |
| `components/Logo.tsx` (comentário) |
| `pages/LandingPage.tsx` |
| `pages/LoginPage.tsx` |

---

## 18. Não alterados (restrição de escopo)

Serviços, Supabase, migrations, RLS, `App.tsx` (rotas/guards), páginas internas (Home, Admin, etc.), `ThemeContext.tsx`, `GymBrandingProvider.tsx`, billing, Stripe/Cakto.

---

## 19. Testes realizados

| Comando | Resultado |
|---------|-----------|
| `npm run build` | **OK** |
| `npm test -- services/__tests__` | **106/106** |
| `npm test` completo | **106 pass**, **19 fail** (UI `React.act` — baseline) |
| `npx tsc --noEmit` | **Não reexecutado nesta sessão**; baseline Fase 034/035: **1132** erros; alterações foram só CSS/TSX apresentacional |

---

## 20. Validação visual / funcional

- **Browser:** não validado ao vivo nesta sessão (recomenda-se `npm run dev:alt` + `#/landing` e `#/login`).
- **Funcional (código):** mesmo handlers de login, slider → hash `#/login`, cadastro e `resetPassword` preservados.

---

## 21. Confirmações

- Supabase Hosted: **não acessado**
- Migrations/SQL: **não executados**
- Deploy: **não**
- Commit/push: **não**
- Fluxos auth/cadastro: **preservados**
- Nutrição: **não reintroduzida**

---

## 22. Pendências — Fase 038

- Primitivos Input/Select/Textarea no `components/ui/`.
- Estender tokens às páginas autenticadas (Home, Sidebar, Premium).
- Recharts com tema dinâmico.
- Remover emojis residuais em `HomePage` e mensagens longas de erro no login (copy).
- Validar contraste WCAG com branding dinâmico de academia.

---

**Fase 038 não iniciada.** Aguardar autorização expressa.