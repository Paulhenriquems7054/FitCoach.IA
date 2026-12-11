# FASE 037.1 — Reorganização da página de Login e primeiro acesso

**Data:** 2025-12-02  
**Base:** Fase 037 (`docs/audits/FASE_037_IMPLEMENTACAO_IDENTIDADE_VISUAL.md`)  
**Escopo:** Apenas UI/UX e encaminhamento para fluxos **já existentes** — sem SQL, RPC, Hosted, auth ou billing.

---

## A. Diagnóstico inicial

### Como a página estava organizada

- Cabeçalho com título **Acesse sua conta**, subtítulo combinado em uma única linha e seletor de tema (Fase 037).
- Um único bloco **Primeiro acesso** com dois botões na ordem invertida em relação à spec:
  - **Criar Conta** (primary) abria o modal de cadastro direto na etapa 2 — fluxo administrativo misturado com aluno.
  - **Tenho Código de Convite** (secondary) abria o modal na etapa 1 (cupom/código opcional), sem deixar claro que o código de academia é usado **após login** em `#/academy-join`.
- Texto auxiliar genérico (“Crie sua conta para testar o app…”).
- Formulário **Já tenho conta** abaixo, com login preservado (e-mail ou usuário + senha) e link “Esqueci a senha”.

### Fluxos já existentes no frontend

| Fluxo | Rota / UI | Serviços |
|-------|-----------|----------|
| Login | `#/login` — `handleLogin` | Supabase Auth, `users` / IndexedDB sync |
| Recuperação de senha | Modal na LoginPage | Supabase reset por e-mail |
| Cadastro (e-mail/senha) | Modal `showSignup`, etapas 1–2 | `authService`, cupom `validateCoupon`, trial |
| Código compartilhado academia (pós-login) | `#/academy-join` — `AcademyJoinPage` | `joinCodeService` → `preview_company_join_code`, `redeem_company_join_code` |
| Convite legado `?invite=` | LoginPage + `acceptInvite` | `inviteService` (adesão individual descontinuada; orientação para academy-join em partes do código) |
| Cupom promocional B2C | Modal etapa 1 + validação | `couponService` / `handleValidateCoupon` |
| Landing → login | `#/landing` slider | Hash `#/login` |

### Fluxos incompletos ou dependentes de Hosted

- **Vínculo aluno via código compartilhado:** implementado no cliente (`AcademyJoinPage`, `joinCodeService`), mas **depende das migrations 022/023+** e RPCs `preview_company_join_code` / `redeem_company_join_code` (e estruturas `companies.join_code`, licenças, etc.) no banco **Hosted**. Documentação de auditorias (Fase 024.6.4, 024.10) indica que **sem apply dessas migrations o fluxo pode estar quebrado em produção** — status **NV/inconclusivo** até validação no Hosted.
- **Convite `?invite=` individual:** ainda há código em `LoginPage` / `inviteService`, mas modelo oficial de adesão aluno é **join code pós-login**; não foi alterado nesta fase.
- **Cupom no signup:** validação local; ativação final de plano depende de backend/billing já existente.

---

## B. Arquivos alterados

| Arquivo | Justificativa |
|---------|----------------|
| `pages/LoginPage.tsx` | Reorganização em três seções visuais; copy do cabeçalho conforme spec; botões encaminham aos mesmos handlers de cadastro/login; contexto UX no modal (`signupUiContext`); link “Esqueci minha senha”; instruções sobre `#/academy-join` sem nova auth |
| `docs/audits/FASE_037_1_ORGANIZACAO_LOGIN.md` | Relatório obrigatório desta fase |

**Não alterados:** `App.tsx`, `AcademyJoinPage.tsx`, `joinCodeService.ts`, Supabase, migrations, billing, Stripe/Cakto.

---

## C. Organização implementada

### Primeiro acesso do aluno (Seção 1)

- Título e descrição conforme spec.
- Botão **Tenho Código de Convite** (primary, destaque visual com borda `primary`).
- Abre o modal de cadastro na **etapa 2** (e-mail/senha), com texto explicando que o código da academia é informado **depois do login** em **Vincular à academia** (`#/academy-join`).
- Texto auxiliar: “Para alunos que ainda não ativaram seu acesso.”
- Nota para quem já tem conta: login + `#/academy-join` para novo vínculo (multi-academia preservado).
- Link opcional no modal: cupom promocional individual → etapa 1 existente (sem mudar validação).

### Cadastro administrativo (Seção 2)

- Bloco **Sou academia ou profissional** separado visualmente.
- Botão **Criar Conta** (secondary) abre o mesmo modal na etapa 2, com `signupUiContext = admin_register` e copy orientando que alunos usam **Primeiro acesso**.

### Login de usuários existentes (Seção 3)

- Título **Já tenho conta**, campos **E-mail ou usuário** / **Senha**, botão **Entrar** — lógica `handleLogin` **inalterada**.
- Link **Esqueci minha senha** (texto atualizado; modal e fluxo Supabase inalterados).

### Recuperação de senha

- Modal e handlers preservados; continua dependente do **e-mail cadastrado** no Supabase Auth.

---

## D. Integrações

### Rotas utilizadas

- `#/login` — página reorganizada.
- `#/academy-join` — referenciada na UI; redirecionamento pós-login permanece como antes (navegação manual ou pós-auth existente no app).

### Serviços utilizados (sem modificação)

- Auth: Supabase via `LoginPage` existente.
- Cadastro: fluxo modal + `handleSignup`, `validateCoupon`, `acceptInvite` (se `invite` na URL).
- Academia: `joinCodeService` apenas na rota `AcademyJoinPage` (não invocado na LoginPage).

### Dependências de backend

- Login / reset: Supabase Auth.
- Cadastro: criação de usuário + perfil `users` (lógica já existente).
- Vínculo academia: RPCs `preview_company_join_code`, `redeem_company_join_code` (migrations **022/023** no repositório).

### Dependências Hosted ainda não disponíveis (se aplicável)

Conforme auditorias do repositório (`FASE_024_6_4`, `FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED`):

- RPCs e schema de **join code compartilhado** podem **não estar aplicados** no Hosted.
- Enquanto isso, a interface local pode ser testada (`npm run dev`), mas **resgate do código em produção não deve ser considerado liberado** sem validação SQL no projeto Hosted.

**Interface:** validável localmente com build e testes de serviço; **produção do fluxo aluno completo** pendente de Hosted.

---

## E. Testes

| Teste | Comando | Resultado |
|-------|---------|-----------|
| Build produção | `npm run build` | **OK** (Vite, ~1m26s) |
| Testes de serviços | `npm test -- services/__tests__` | **106/106** passed |

### Erros pré-existentes vs novos

- **TypeScript global (`tsc --noEmit`):** dívida antiga não reavaliada nesta fase; alterações limitadas à LoginPage sem novos erros de compilação no build Vite.
- **Jest suite completo (`npm test`):** falhas `React.act` em testes de componentes — **pré-existentes**, não executados como gate desta fase.
- **Nenhuma falha nova** atribuída à reorganização do login nos testes de `services/__tests__`.

### Validação manual recomendada (não automatizada neste relatório)

- Tema claro/escuro no toggle da LoginPage.
- Responsividade: `max-w-lg`, seções empilhadas em mobile.
- Três caminhos abrem modal/login corretamente.
- Cupom opcional ainda acessível a partir do fluxo aluno.

---

## F. Segurança e preservação

- **Autenticação:** não alterada; sem auth paralela; Supabase Auth intacto.
- **Código de convite:** explicitado na UI que **não substitui senha**; resgate continua apenas autenticado em `redeem_company_join_code`.
- **E-mail:** continua identificador de login e base da recuperação de senha.
- **Hosted / SQL / RLS / RPCs:** **nenhuma alteração** nesta fase.
- **Billing:** nenhuma mudança em Stripe, Cakto ou planos.

---

## G. Pendências

1. **Validar no Supabase Hosted** aplicação das migrations **022/023** (e hardening 022b) e existência das RPCs de join code antes de liberar o fluxo aluno em produção.
2. **Teste E2E manual** em staging: cadastro aluno → login → `#/academy-join` → preview/redeem com código real.
3. **Comunicação de produto:** alinhar se o botão “Tenho Código de Convite” deve no futuro incluir passo educativo intermediário (sem código) ou deep-link pós-login — hoje segue o desenho oficial create-account-first.
4. **Convite `?invite=`:** revisar depreciação total vs mensagens na LoginPage (fora do escopo 037.1).
5. **Tipografia/copy no modal etapa 1:** labels ainda mencionam “Código Mestre” para cupons — legado; não alterado para não expandir escopo.

---

## Critério de conclusão (checklist)

- [x] Três caminhos claros na LoginPage
- [x] Layout alinhado à identidade Fase 037 (`auth-shell`, tokens, Card, Button)
- [x] Fluxos preexistentes preservados (login, signup, forgot, academy-join referenciado)
- [x] Nenhuma funcionalidade fictícia ou mock de convite
- [x] `npm run build` aprovado
- [x] Relatório criado
- [x] Sem commit, push, deploy ou alteração Hosted

**Fase 037.1 concluída.** Não avançar para Fase 038 neste pacote.