# FASE 036 — Auditoria visual e diagnóstico de experiência (FitCoach.IA)

**Data:** 2025-12-02  
**Tipo:** READ-ONLY (nenhum arquivo de código, CSS, config ou dependência foi modificado nesta fase)  
**Direção visual aprovada (futura):** Esportivo moderno  
**Evidência principal:** análise estática do repositório (`App.tsx`, `pages/`, `components/`, `index.css`, Tailwind, temas)  
**Evidência visual em browser:** não realizada (servidor local instável na sessão do auditor; ver §17)

---

## 1. Resumo executivo

O FitCoach.IA usa **React 19 + Vite 5 + Tailwind 3** com camada **ui/** enxuta (Button, Card, Modal, Alert, Toast, Skeleton) e **dezenas de páginas** com estilos Tailwind **ad hoc** em cada tela. O tema **claro/escuro** é sólido no núcleo (`ThemeContext`, `darkMode: 'class'`, padrão `slate` + `primary`), mas a identidade ainda oscila entre **“SaaS genérico verde”** e resíduos de copy/marca antiga (**nutrição** em `index.html`, comentário “Academia.IA” no `Logo`).

**Pontos fortes (código):** tokens parciais via `--gym-primary`; white-label com `GymBrandingProvider`; ícones SVG próprios consistentes na Sidebar; Landing com interação distintiva; cadastro com rótulo **E-mail** correto.

**Pontos críticos (código):** login rotulado **“Nome *”** com placeholder “Seu nome”, enquanto a lógica aceita e-mail/username/nome (P0). Duplicidade de logos na `LoginPage` (fundo + card). `HomePage` e fluxos usam **emojis em títulos** (💪, 📋). Páginas órfãs (`B2BPage`, `GymFinanceDashboardPage`) e componentes de comunidade sem rota. Meta PWA em `index.html` ainda descreve “Coach Nutricional”.

**Conclusão:** base técnica suficiente para um Design System esportivo, mas **consistência visual e marca** exigem fase de implementação dedicada (037+), começando por shell, tokens e autenticação.

---

## 2. Arquitetura visual atual

### 2.1 Stack

| Camada | Tecnologia | Versão (package.json) |
|--------|------------|----------------------|
| UI framework | React | ^19.2.0 |
| Build | Vite | ^5.4.21 |
| Linguagem | TypeScript | ~5.8.2 |
| Estilos | Tailwind CSS | 3.4.18 |
| Ícones | SVG custom (`components/icons/`, 43 arquivos) | — |
| Ícones pontuais | `@heroicons/react` | ^2.2.0 (~13 arquivos) |
| Gráficos | `recharts` | ^3.3.0 |
| Util classe | `clsx` | ^2.1.0 |

**Não há** biblioteca de componentes completa (MUI, Chakra, Radix, shadcn). **Não há** Framer Motion; animações via Tailwind + CSS (`index.css`).

### 2.2 Sistema de estilos

- **Tailwind** (`tailwind.config.js`): `darkMode: 'class'`, fonte `Inter`, escala `primary` mapeada a CSS vars, breakpoint extra `xs: 375px`.
- **CSS global** (`index.css`): reset, animações toast/fade/slide, focus `outline` **azul** `rgb(59 130 246)` (não alinhado à marca verde).
- **Design tokens:** parciais em `:root` e `GymBrandingProvider` (`--gym-primary`, secondary, accent, opcional background/text).
- **Sem** arquivo central de tokens para espaçamento, radius, sombras semânticas ou tipografia além do extend Tailwind.

### 2.3 Layout principal

- **`components/layout/Layout.tsx`:** Header + Sidebar drawer + conteúdo + `TrainingCoachAssistant` + gates trial/block.
- **`components/Header.tsx`:** ações globais, seletor empresa, logout.
- **`components/layout/Sidebar.tsx`:** navegação por papel (aluno, admin, dev), ícones custom, overlay mobile.
- Rotas **públicas** sem Layout completo: `/landing`, `/presentation`, `/login`, `/premium`, `/welcome-survey`, `/onboarding`.

### 2.4 Responsividade (código)

- Padrão Tailwind `sm:` / `md:` / `lg:` em Layout e páginas principais.
- `overflow-x: hidden` em `html`, `body`, `#root`.
- Tabelas administrativas com `overflow-x-auto` (ex.: `StudentManagementPage`).
- `viewport` com `maximum-scale=1.0, user-scalable=no` em `index.html` — impacto em acessibilidade (hipótese P1, validação visual pendente).

---

## 3. Inventário de páginas e rotas

Roteamento: **hash** (`#/rota`) via `useRouter` + `App.tsx`.

### 3.1 Fluxo de entrada (implementado)

| Nome | Rota | Arquivo | Layout | Evidência / notas |
|------|------|---------|--------|-------------------|
| Splash / entrada interativa | `/landing` | `pages/LandingPage.tsx` | Standalone | Slider CTA, glassmorphism; redireciona pós-conclusão |
| Apresentação | `/presentation` | `pages/VideoPresentationPage.tsx` | Standalone | Vídeo; flag `fitcoach.presentation.seen` |
| Login / cadastro / convite | `/login` | `pages/LoginPage.tsx` | Standalone (Toast) | Fluxo unificado; arquivo muito grande (~2k+ linhas) |
| Enquete pós-login | `/welcome-survey` | `pages/WelcomeSurveyPage.tsx` | Variável | Pesquisa treino |
| Onboarding perfil | `/onboarding` | `components/Onboarding.tsx` | Standalone | Perfil inicial |
| Comercial | `/premium` | `pages/PremiumPage.tsx` | GymBranding parcial | Marketing planos |

**Splash screen:** não há arquivo “Splash.tsx”; papel cumprido por **`LandingPage`** + fluxo `landing → presentation → login` (código em `App.tsx`).

**Recuperação de senha:** embutida em `LoginPage` (modal/estados `forgotPassword*`), não rota dedicada.

### 3.2 Área autenticada (Layout + Sidebar)

| Área | Rota | Arquivo | Papel principal |
|------|------|---------|-----------------|
| Home / hub | `/` | `pages/HomePage.tsx` ou redirect | Todos; admin B2C pode cair em `AdminDashboardPage` |
| Relatórios | `/reports` | `ReportsPage.tsx` | Aluno / geral |
| Desafios | `/desafios` | `ChallengesPage.tsx` | Gamificação |
| Biblioteca | `/biblioteca` | `LibraryPage.tsx` | Exercícios |
| Perfil | `/perfil` | `ProfilePage.tsx` | Todos |
| Configurações | `/configuracoes` | `SettingsPage.tsx` | Branding academia, prefs |
| Wellness / planos | `/wellness` | `WellnessPlanPage.tsx` | Treino/wellness |
| Análise progresso | `/analysis` | `AnalysisPage.tsx` | Evolução |
| Privacidade | `/privacy` | `PrivacyPage.tsx` | Dados / export |
| Calendário | `/calendar` | `CalendarPage.tsx` | Agendamentos |
| Treinos pré-config. | `/treinos-pre-configurados` | `PreconfiguredWorkoutsPage.tsx` | Academia / treino |
| Treino (trainer) | `/trainer-workout` | `TrainerWorkoutPage.tsx` | Personal / professor |
| Planos IA aluno | `/student-ai-plans` | `StudentAiPlansPage.tsx` | Aluno academia |
| Billing | `/billing` | `BillingPage.tsx` | Assinatura |
| Planos catálogo | `/plans` | `PlansPage.tsx` | Comercial |

### 3.3 Academia / admin / super admin

| Área | Rota | Arquivo |
|------|------|---------|
| Admin academia | `/gym-admin` | `GymAdminPage.tsx` |
| Gestão alunos | `/student-management` | `StudentManagementPage.tsx` (muito grande, múltiplas tabelas) |
| Permissões | `/permissions` | `PermissionsManagementPage.tsx` |
| Super Admin / dev | `/admin-dashboard` | `AdminDashboardPage.tsx` |
| Dashboard “professional” | `/professional` | `ProfessionalDashboardPage.tsx` → `components/Dashboard.tsx` |
| Ativação código | `/activation`, `/activation-success` | `ActivationScreen.tsx`, `ActivationSuccessPage.tsx` |
| Entrada academia | `/academy-join` | `AcademyJoinPage.tsx` |
| Status assinatura | `/subscription-status` | `SubscriptionStatusScreen.tsx` |
| Troca plano | `/change-plan` | `ChangePlanPage.tsx` |
| Seed demo (dev) | `/create-default-users` | `CreateDefaultUsersPage.tsx` |

### 3.4 Páginas existentes **sem rota** em `App.tsx` (órfãs)

| Arquivo | Observação |
|---------|------------|
| `pages/B2BPage.tsx` | Não referenciada no switch de rotas |
| `pages/GymFinanceDashboardPage.tsx` | Não referenciada |

### 3.5 Comunidade

Componentes (`Feed.tsx`, `CreatePostModal.tsx`, `PostCard.tsx`, etc.) existem, mas **não há rota** `pages/*` dedicada nem item claro na Sidebar auditada — funcionalidade **não exposta** no mapa de rotas atual (código).

### 3.6 Redirects legados (nutrição removida)

`#/generator`, `#/analyzer`, `#/smart-meal` → `#/wellness` (`App.tsx`) — preservado das Fases 031–034.

---

## 4. Inventário de componentes visuais

### 4.1 Camada `components/ui/` (design system parcial)

| Componente | Arquivo | Variantes / notas |
|------------|---------|-------------------|
| Button | `Button.tsx` | primary (gradient), secondary, danger; sm/md/lg |
| Card | `Card.tsx` | shadow-lg, hover lift, dark ring |
| Modal | `Modal.tsx` | overlay + painel |
| Alert | `Alert.tsx` | tipos success/error/… |
| Toast | `Toast.tsx` | provider + animação CSS |
| Skeleton | `Skeleton.tsx` | loading |
| Avatar, PhotoUploader, GifLoader, PremiumGate | diversos | domínio específico |

**Ausentes como primitivos reutilizáveis:** Input, Select, Textarea, Badge, Tabs, Tooltip, Pagination, Dropdown, Table — **implementados inline** nas páginas com classes Tailwind repetidas.

### 4.2 Duplicação / inconsistência (código)

| Padrão | Evidência | Classificação |
|--------|-----------|---------------|
| Botões fora do `Button` | Várias páginas (Premium, Landing, Settings) | P1 consistência |
| Inputs nativos estilizados à mão | `LoginPage`, modais | P1 |
| Dois modais recarga | `RecargaModal.tsx`, `RechargeModal.tsx` | P1 dívida |
| Login legado | `LoginOrRegister.tsx`, `InviteCodeEntry.tsx` vs `LoginPage` monolítico | P2 |
| `RechargeModal` / naming | Ortografia mista PT/EN em componentes | P3 |

### 4.3 Ícones

- **Predominância:** SVG React custom (Sidebar, Header).
- **Heroicons:** uso esporádico (Premium, Challenges, banners trial).
- **Emojis:** títulos e mensagens (`HomePage`, erros `LoginPage`, Settings upload “📤”) — afeta percepção “app genérico/IA”.

---

## 5. Diagnóstico da identidade visual

### 5.1 Marca

| Elemento | Estado (código) | Problema |
|----------|-----------------|----------|
| Nome produto | FitCoach.IA na maior parte | OK |
| `Logo.tsx` | Imagem `/icons/play_store_512.png` ou logo academia | Comentário interno “Academia.IA” desalinhado |
| `index.html` meta description | “Coach **Nutricional** Inteligente” | P0 marca (contradiz Fases 031–034) |
| `manifest.json` description | “Coach de **Treino**” | OK |
| Login | até 3 instâncias img logo (fundo, card, convite) | P1 duplicidade visual |
| Landing | Logo header + knob slider | OK intenção hero |

### 5.2 Cores (inventário)

| Token / uso | Valor típico | Onde |
|-------------|--------------|------|
| Primária | `--gym-primary` ~ `#22c55e` / emerald | Tailwind `primary-*`, branding |
| Superfície clara | `bg-white`, `bg-slate-50` | Cards, páginas |
| Superfície escura | `dark:bg-slate-800/900` | Padrão recorrente |
| Texto | `slate-900` / `slate-400` dark | Hierarquia razoável |
| Focus global | azul `rgb(59 130 246)` | `index.css` — **não** esportivo/brand |
| Gradientes | `bg-gradient-to-br` em Button, Premium, Landing | Uso moderado a alto em comercial |

**Hardcoded:** centenas de classes `slate-*` e `primary-*` sem abstração semântica (`surface-elevated`, `text-muted`).

### 5.3 Tipografia

- **Família:** Inter (Tailwind + `index.css`); carregamento via `index.html` (Google Fonts — verificar link no arquivo completo).
- **Hierarquia:** `text-2xl/3xl font-bold` em títulos de página; corpo `text-sm/base`.
- **Decorativa:** não identificada; emojis substituem ícones em vários títulos.

### 5.4 Espaçamento e geometria

- Cards: `rounded-xl`, sombras `shadow-lg`, hover `-translate-y-1` (Card padrão).
- Formulários login: `rounded-lg`, padding `px-3 py-2`.
- Densidade: `StudentManagementPage` e `AdminDashboardPage` — alta densidade admin (código); hipótese de sobrecarga visual em desktop.

---

## 6. Diagnóstico tema claro

| Aspecto | Avaliação (código) |
|---------|-------------------|
| Fundo | `bg-slate-50` / white em Layout |
| Contraste texto | Boa em padrão slate-700/900 |
| Cards | Brancos com sombra slate-200 |
| Primária | Verde vibrante; legível em CTAs |
| Risco | Áreas com `bg-slate-100/50` + bordas tracejadas (login “Primeiro acesso”) podem parecer “wireframe” em claro |

**Classificação geral tema claro:** **B** em componentes ui/; **B/C** em páginas com estilos locais e gradientes comerciais.

---

## 7. Diagnóstico tema escuro

| Aspecto | Avaliação (código) |
|---------|-------------------|
| Default | `ThemeContext` default `themeSetting: 'dark'` |
| Persistência | IndexedDB `theme_setting` + fallback `localStorage` |
| Superfícies | `slate-800/900`, rings `slate-200/10` |
| Primária | `primary-300/400` em destaques |
| Risco | Muitos `slate-800/50` semânticos iguais → pouca hierarquia entre níveis |
| Gráficos Recharts | **D** — sem tema central auditado (cores provavelmente fixas por página) |

**Classificação tema escuro:** **B** (funcional, porém “painel escuro genérico”, não identidade esportiva dedicada).

### 7.1 Matriz tema (amostra)

| Componente | Claro | Escuro | Classe |
|-----------|-------|--------|--------|
| `Card` | A | A | `dark:` explícito |
| `Button` secondary | A | A | |
| `LoginPage` inputs | A | A | |
| `GymBrandingProvider` | B | B | injeta vars; nem todas as telas consomem `gym-text/background` |
| `PremiumPage` gradients | B | B | possível saturação excessiva |
| Focus outline global | C | C | azul fixo |
| PWA splash meta | D | D | copy nutricional |

---

## 8. Auditoria de autenticação (código)

### 8.1 Fluxo

1. `#/landing` → (opcional) `#/presentation` → `#/login`
2. Login: username/email + senha; cadastro com **E-mail**; convite; recuperação senha por **nome de usuário** (`forgotPasswordUsername`).

### 8.2 Achados

| # | Ponto | Evidência | Prioridade |
|---|--------|-----------|------------|
| 1 | Campo login rotulado **“Nome *”**, placeholder “Seu nome”, `id="username"` | `LoginPage.tsx` ~1646–1656 | **P0** — conflito com regra “E-mail” e com lógica que aceita e-mail |
| 2 | Cadastro usa **“E-mail *”** corretamente | ~2073 | OK |
| 3 | Múltiplos logos na mesma tela | fundo + card + modal convite | **P1** |
| 4 | `LoginPage` monolítica | manutenção e consistência visual difíceis | **P1** |
| 5 | Emojis em mensagens de erro/sucesso | strings em `LoginPage` | **P2** |
| 6 | Tema toggle na login | Sun/Moon icons | **A** compatível |
| 7 | Coerência Landing → Login | Landing mais “marketing”; Login mais “form admin” | **P1** transição de identidade |

**Validação visual:** pendente (browser não usado nesta fase).

---

## 9. Auditoria por perfil (código + estrutura)

### 9.1 Academia (admin)

- **Home efetivo:** muitos admins veem `AdminDashboardPage` em `/` (lógica `App.tsx`).
- **Telas:** `GymAdminPage`, `StudentManagementPage`, `SettingsPage` (branding), `BillingPage`, `PermissionsManagementPage`, treinos pré-configurados.
- **UX (hipótese):** navegação Sidebar filtrada por `adminAllowedRoutes`; densidade alta em gestão de alunos.
- **Oportunidade:** dashboard academia com KPIs esportivos (ocupação, adesão treino) vs tabelas cruas — Fase 039.

### 9.2 Personal trainer / professor

- `TrainerWorkoutPage`, `student-management` (se autorizado), biblioteca, calendário.
- `ProfessionalDashboardPage` é wrapper fino sobre `Dashboard.tsx` — possível subutilização de rota `/professional`.

### 9.3 Aluno

- `HomePage` com cards acesso rápido + emojis; `wellness`, `biblioteca`, `desafios`, `calendar`, `billing`.
- Bloqueios: `AccessBlockChecker`, paywalls IA.

### 9.4 Super Admin / desenvolvedor

- `AdminDashboardPage` (dev sempre em `/` default).
- `CreateDefaultUsersPage` guardado por ambiente demo.

### 9.5 B2C com assinatura

- Redirect para `AdminDashboardPage` em `/` — **pode confundir** usuário final não-admin (hipótese P1; validar com produto).

---

## 10. Auditoria de responsividade (somente código)

| Largura | Evidência no código |
|---------|---------------------|
| 1440 / 1280 | `max-w` em Layout; grids em Home/Premium |
| 768 | Sidebar overlay; `sm:` breakpoints |
| 390 / 360 | `xs: 375px`; `min-h-[44px]` em Button (touch) |
| Tabelas | `overflow-x-auto` em StudentManagement |
| Modais | `Modal.tsx` — revisar max-height mobile (hipótese) |

**Não testado** em viewport real nesta fase — itens acima são **evidência de código** ou **hipótese**.

---

## 11. Problemas de qualidade visual (“genérico / IA”)

| Sinal | Exemplo | Contexto |
|-------|---------|----------|
| Emojis em UI | `HomePage` “💪 Acesso Rápido” | Reduz profissionalismo |
| Gradientes em CTAs | `Button` primary | Aceitável se padronizado esportivo |
| Card hover lift global | `Card.tsx` | Pode cansar em listas longas |
| Copy legado nutrição | `index.html` meta | Marca incoerente |
| Sparkles / Wand icons | Sidebar wellness | Risco “magia IA” vs performance atlética |
| Premium page densidade | 14+ gradient refs (grep) | SaaS comercial pesado |
| Alta fragmentação | 33 páginas + 133 TSX em components | Sem shell unificado de formulários |

---

## 12. Proposta preliminar de Design System (não implementado)

### 12.1 Identidade esportiva moderna

| Token | Proposta |
|-------|----------|
| Primária | Verde performance (`#16A34A` base) + variante “neon” para dark (`#4ADE80`) |
| Secundária | Slate grafite (`#0F172A` / `#1E293B`) — não preto puro |
| Acento energia | Âmbar/laranja controlado (`#F59E0B`) para PRs, alertas, badges streak |
| Neutros | Escala `neutral` dedicada (substituir uso livre `slate` aos poucos) |
| Semântica | `success`, `warning`, `danger`, `info` desacoplados de `primary` |
| Tipografia | Inter + opcional display **condensed** só para hero (ex.: números de treino) |
| Ícones | 100% biblioteca única (fechar Heroicons OU pack custom) |
| Imagens | Tratamento consistente: cantos `rounded-2xl`, overlay escuro em heroes |

### 12.2 Componentes (futuro)

- **Button:** solid / outline / ghost / danger; sem gradiente no default (gradient só em CTA hero).
- **Input / Select / Textarea:** altura 44px, label, erro, `dark:` nativo.
- **Card:** variantes `elevated`, `outline`, `interactive` (sem hover em listas).
- **Table:** sticky header, zebra sutil, empty state padrão.
- **Modal / Sheet:** mobile = bottom sheet.
- **Nav:** sidebar colapsável + ícones + labels; header com breadcrumb.
- **Charts:** tema Recharts via CSS vars.
- **Empty / Loading:** Skeleton + ilustração treino (não emoji).

### 12.3 Temas

| | Claro | Escuro |
|-|-------|--------|
| Fundo | `#F8FAFC` | `#0B1220` |
| Superfície | `#FFFFFF` | `#151C2E` |
| Elevação | sombra suave | borda `1px` + leve glow primário |
| Texto | `#0F172A` / `#64748B` | `#F1F5F9` / `#94A3B8` |
| Focus ring | `primary-500` | `primary-400` |

Persistência: manter `ThemeContext`; adicionar tokens em `:root` e `.dark`.

### 12.4 Layout

- Grid 12 col; conteúdo max `1280px` (dashboard), `720px` (auth).
- Sidebar `280px` / collapsed `72px`.
- Header `64px` fixo.
- Breakpoints: manter Tailwind + validar `390px`.

---

## 13. Matriz de prioridades (amostra)

| ID | P | Item | Evidência | Impacto | Fase sugerida |
|----|---|------|-----------|---------|---------------|
| V-001 | P0 | Login “Nome” vs e-mail/username | `LoginPage` label | Confusão credenciais, suporte | 037 |
| V-002 | P0 | Meta `index.html` nutricional | linha 13 | Marca errada, SEO/PWA | 037 |
| V-003 | P1 | Duplicidade logo login | 3× `<img>` | Poluição visual | 037 |
| V-004 | P1 | DS sem Input/Select | só ui/ básico | Inconsistência | 038 |
| V-005 | P1 | Focus azul global | `index.css` | Marca quebrada | 038 |
| V-006 | P1 | B2C → AdminDashboard em `/` | `App.tsx` | UX errado perfil | 039 |
| V-007 | P1 | `user-scalable=no` | `index.html` | A11y zoom | 038 |
| V-008 | P2 | Emojis em títulos Home | `HomePage` | Visual amador | 039 |
| V-009 | P2 | Heroicons + custom icons | grep | Inconsistência | 038 |
| V-010 | P2 | Páginas órfãs B2B/Finance | sem rota | Confusão dev | 040 ou remover |
| V-011 | P2 | Comunidade sem rota | components only | Feature fantasma | 040 |
| V-012 | P3 | Card hover sempre | `Card.tsx` | Micro-interação excessiva | 040 |
| V-013 | P3 | Logo comment Academia.IA | `Logo.tsx` | Dívida doc | 037 |

---

## 14. Riscos e dependências

| Risco | Descrição |
|-------|-----------|
| Escopo visual vs funcional | `LoginPage` e `StudentManagementPage` enormes — refactor visual exige testes auth/academia |
| White-label | `GymBrandingProvider` deve continuar após DS |
| Temas | Qualquer token novo deve mapear `--gym-*` |
| Recharts | Cores fixas podem quebrar dark |
| Nutrição | Não reintroduzir rotas/serviços; apenas corrigir metadados e copy |
| Testes | Jest UI frágil (`React.act`); validar auth manualmente pós-037 |

---

## 15. Plano recomendado Fases 037–040

| Fase | Foco | Entregáveis |
|------|------|-------------|
| **037** | Fundação marca + auth | Tokens CSS; corrigir login label; `index.html`/PWA copy; shell login/landing alinhados |
| **038** | Design System core | Input, Select, Badge, focus ring; tema claro/escuro paritário; Header/Sidebar |
| **039** | Páginas produto | Home, Wellness, Library, Trainer, Student flows; reduzir emojis |
| **040** | Admin + polish | StudentManagement tables; charts tema; empty states; auditoria contraste WCAG |

---

## 16. Testes e evidências disponíveis

| Evidência | Disponível nesta fase? |
|-----------|----------------------|
| Inventário rotas `App.tsx` | Sim |
| Leitura componentes ui/ e ThemeContext | Sim |
| Build produção (sessões anteriores) | Sim (referência Fase 035) |
| Capturas 1440/390px | **Não** |
| Inspeção browser ao vivo | **Não** (porta 3000 / ambiente) |

---

## 17. Limitações da auditoria

1. **Nenhuma sessão visual** no browser nesta fase — conclusões de overflow, contraste real e animações são majoritariamente **código** ou **hipótese**.
2. Arquivos muito grandes (`LoginPage`, `StudentManagementPage`, `SettingsPage`) foram **amostrados**, não linha a linha.
3. Não foi avaliado Hosted, e-mails transacionais ou telas fora do SPA.
4. Pasta `openGym-main/` **fora do escopo** FitCoach web.

---

## 18. Confirmação READ-ONLY

Durante a Fase 036 foi criado **apenas** este documento:

- `docs/audits/FASE_036_AUDITORIA_VISUAL_FITCOACH.md`

**Nenhum** outro arquivo do projeto foi alterado, criado ou removido. Não houve commit, push, deploy, SQL ou mudança no Supabase Hosted.

---

## Aguardando autorização

A Fase 036 **não autoriza** a Fase 037 (implementação). Aguardando aprovação expressa para iniciar fundação visual e correções priorizadas (P0/P1).