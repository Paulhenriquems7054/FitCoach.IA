# FASE 038 — Auditoria de prontidão do fluxo de entrada de academias

**Data:** 2025-12-02  
**Tipo:** Auditoria técnica **READ-ONLY** (repositório local)  
**Supabase Hosted:** **não acessado** pelo Cursor — lacunas classificadas como **PENDENTE DE VALIDAÇÃO HOSTED**  
**Validação:** `npm run build` — **OK** (~1m32s); testes não reexecutados nesta fase (sem alteração de código)

---

## 1. Resumo executivo

O FitCoach.IA possui **base de arquitetura B2B** no repositório (`companies`, licenças, join code compartilhado, autorização por RPC, webhook Cakto, páginas de administração de academia), porém **não implementa o fluxo comercial descrito na Fase 038** (Painel Master operador → cadastro manual da academia → convite individual por e-mail ao administrador → ativação com senha → onboarding admin).

O desenho **efetivo** hoje é, em grande parte:

1. **Provisionamento comercial** via **pagamento Cakto** (Edge `cakto-webhook`, service role) ou função `createCompany` **sem UI** de Painel Master.
2. **Administrador** deve **criar conta** no login, autenticar-se e **resgatar `master_code`** (`redeem_master_code`, migration `023b`) — **sem** fluxo `inviteUserByEmail` acionável pelo Super Admin na UI.
3. **Alunos**: criar conta individual → login → `#/academy-join` → RPC `preview_company_join_code` / `redeem_company_join_code` (migrations **022/023**).
4. **Isolamento** parcial: `get_platform_authorization_context`, `get_user_company_links`, `ActiveCompanyContext`, checagens em serviços — **complementado** por filtros no React e **dívida** em `AdminDashboardPage` / `studentManagementService` (IndexedDB).

**Achados críticos (repositório):**

| ID | Achado | Impacto |
|----|--------|---------|
| B-038-01 | **Ausência de UI** de cadastro/provisionamento de academia no “Painel Master” | Etapas 1–2 do fluxo pretendido **não existem** |
| B-038-02 | **Sem convite Supabase Auth** / `inviteUserByEmail` para admin solicitado pelo operador | Etapas 6–7 do fluxo pretendido **não existem** |
| B-038-03 | **Esqueci minha senha** na `LoginPage` usa **IndexedDB** (`databaseService.resetPassword`), não e-mail Supabase | Recuperação real de conta cloud **não atendida** |
| B-038-04 | **Join code** e RPCs 022–025 **dependem de apply no Hosted** — histórico 024.10: **não apto** / NV | Produção **indeterminada** sem coleta manual |
| B-038-05 | Tabela **`invites`** no Hosted (evidência histórica 024.10): RLS off + grants amplos | Staff convites / enumeração — risco **BLOQUEADOR** em prod |

### Conclusão obrigatória

**O FitCoach.IA está pronto hoje para receber uma academia real pelo fluxo descrito?**

**Classificação: NÃO** — existem **bloqueadores** que impedem a entrada **segura** e **operacional** conforme o roteiro comercial da Fase 038 (Painel Master + convite admin por e-mail + paridade Hosted).  
**Complemento:** **PARCIALMENTE** apenas para um roteiro **alternativo** (compra Cakto + master code + join code), **condicionado** a Hosted aplicado e correções de segurança — não equivalente ao fluxo especificado.

---

## 2. Arquitetura atual identificada

```mermaid
flowchart TB
  subgraph comercial [Comercial]
    Cakto[Cakto checkout]
    Webhook[cakto-webhook Edge]
    Cakto --> Webhook
  end
  subgraph dados [Postgres - migrations locais]
    Co[companies]
    CL[company_licenses]
    CM[company_memberships]
    Inv[invites legado]
    Webhook --> Co
    Webhook -->|generate_company_join_code| Co
  end
  subgraph auth [Auth]
    LP[LoginPage signUp/signIn]
    SA[Supabase Auth]
    LP --> SA
  end
  subgraph admin [Admin academia]
    MC[redeem_master_code RPC 023b]
    AD[AdminDashboardPage / StudentManagementPage]
    MC --> CM
    AD --> CL
  end
  subgraph aluno [Aluno]
    AJ[AcademyJoinPage]
    JC[joinCodeService RPCs]
    AJ --> JC
    JC --> CL
  end
  SA --> MC
  SA --> JC
```

| Camada | Peças principais |
|--------|------------------|
| Painel “global” | `pages/AdminDashboardPage.tsx` — métricas, API keys, assinaturas; **não** cadastra `companies` |
| Plataforma | `services/platformAuthorizationService.ts`, migration `017`, papéis `platform_super_admin` / `platform_developer` |
| Academia (tenant) | `companies`, `company_licenses`, `company_memberships`, `users.gym_role` / espelhos `academy_id` |
| Provisionamento | `supabase/functions/cakto-webhook/index.ts`, `services/companyService.createCompany` |
| Join aluno | `joinCodeService`, `AcademyJoinPage`, RPCs em `022`/`023` |
| Admin claim | `masterCodeService.linkUserToCompanyByMasterCode` → `redeem_master_code` (`023b`) |
| Multi-tenant UI | `context/ActiveCompanyContext.tsx`, `userCompanyLinksService` |

---

## 3. Fase A — Painel Master

### Página e proteção

| Item | Evidência |
|------|-----------|
| Rota | `#/admin-dashboard` — `App.tsx` L903 |
| Proteção | `useAuthorizationFlags`: `canPlatformOperations` = developer **ou** super admin; gym admin vê escopo da academia |
| **Não é “Painel Master” de provisionamento** | Nenhum `insert` em `companies` em `AdminDashboardPage.tsx` (grep sem matches) |

### A.1 — Campos de cadastro da academia

| Campo desejado (Fase 038) | Existe no código? | Onde |
|---------------------------|-------------------|------|
| Nome da academia | Parcial | Webhook usa `planName + customerEmail`; `createCompany` aceita `name` |
| Identificação empresarial (CNPJ) | Parcial | `companyService.createCompany` — campo `cnpj` opcional; webhook **não** envia |
| E-mail de contato | Sim | `companies.email` |
| Responsável | **Não** (campo dedicado) | Apenas `owner_id` após redeem |
| Plano contratado | Sim | `plan_type`, `plan_name`; webhook mapeia slugs Cakto |
| Quantidade de vagas | Parcial | `max_licenses` do plano ou `alunos_max` (manual); **não** editável na UI Master |
| Situação comercial | Parcial | `status`, `payment_status` — webhook define; `gymSubscriptionService` altera em dev |
| Início / validade assinatura | Parcial | `started_at`, `expires_at`, `next_billing_date` no webhook |

**UI Master para preencher estes campos:** **AUSENTE**.

### A.2 — Provisionamento

| Critério | Situação |
|----------|----------|
| Cria registro `companies` | Sim — webhook / `createCompany` |
| ID estável | UUID `companies.id` |
| Join code | Webhook chama `generate_company_join_code` + UPDATE; falha **não aborta** empresa (warn log L426–432) |
| Duplicidade | Sem idempotência explícita por `transactionId` documentada no insert (há `cakto_transaction_id`; reprocessamento depende de webhook idempotência) |
| Transacional | **Não** — company + gym + join_code em passos separados |
| UI operador | **Ausente** |

### A.3 — Resultado do provisionamento

**Acionado (webhook, service role):** `generate_master_code`, INSERT `companies`, opcional `join_code`, INSERT `gyms`, e-mail `sendActivationEmail` (interno ao webhook).  
**Não comprovável pela UI** que join code foi gravado se RPC 022 ausente no Hosted.

---

## 4. Fase B — Convite e conta do administrador

### O que a especificação pede vs. repositório

| Esperado | Encontrado |
|----------|------------|
| Operador Master informa e-mail e dispara convite | **AUSENTE** — sem tela, sem `inviteUserByEmail` |
| E-mail com link de ativação / senha | Parcial — **Cakto** envia e-mail pós-pagamento (`sendActivationEmail`); não é convite Auth individual |
| `inviteUserByEmail` | **SEM REFERÊNCIA** no app FitCoach (fora de `openGym-main/`, ecossistema distinto) |

### Caminhos existentes para admin/staff

1. **`redeem_master_code` (`023b`):** usuário **já autenticado**; e-mail Auth coincide com `companies.email` **ou** já é `owner_id`; promove `gym_role=admin`, `company_memberships` owner — alunos recebem `use_join_code`.
2. **`inviteService.createInvite`:** usado em `StudentManagementPage` para papel `personal` — INSERT em `invites`; **não envia e-mail** no serviço.
3. **`acceptInvite` + `link_staff_company_membership`:** staff com código na URL; aluno **rejeitado** (erro explícito L145–148).

### B.1 — Associação admin ↔ academia

- **Determinação de `company_id`:** `redeem_master_code` por master code; membership `owner`; espelhos em `users`.
- **Somente backend para vínculo forte:** redeem e link_staff são RPC DEFINER; porém `acceptInvite` ainda faz UPDATE em `users` após RPC (fluxo **não totalmente atômico** no TS).
- **Admin sem vínculo:** possível criar conta B2C sem resgatar master code → sem academia até redeem.
- **Academia errada:** master code amarra empresa correta; risco maior em **SELECT exposto** em `ActivationSuccessPage` por e-mail (L43–49).

### B.2 — Segurança convites

| Verificação | Status |
|-------------|--------|
| Só Super Admin solicita convite na UI Master | **N/A** — fluxo não existe |
| `service_role` no browser | Não — cliente usa anon key |
| Convite não escolhe empresa arbitrária (staff) | RPC `link_staff` valida convite + empresa |
| Escalada via `invites` | **Risco Hosted** documentado 024.10 (RLS off) — **PENDENTE revalidação** |

---

## 5. Fase C — Login e acesso do administrador

**Entrada:** `https://fit-coach-ia.vercel.app/` → landing/login (`LoginPage`, hash `#/login`).

| # | Pergunta | Resposta (evidência código) |
|---|----------|----------------------------|
| 1 | Login e-mail/senha após ativação? | **Parcial** — `supabase.auth.signInWithPassword` em `LoginPage`; ativação Auth depende confirmação Supabase (config externa) |
| 2 | Como é admin? | `get_platform_authorization_context` → `gym_role`, `company_memberships`; ou `isGymAdmin` |
| 3 | Qual academia? | `gym_id` / `activeCompanyId` / links RPC; multi-academia via `ActiveCompanyContext` |
| 4 | Acesso após vínculo? | Guards em `App.tsx` L700–724; fail-closed parcial se RPC falhar |
| 5 | Ambiente correto? | Admin tende a `AdminDashboardPage` em `/` se `isGymAdmin` (L937–938) |
| 6 | Dados de outra academia? | **Backend** deve filtrar via RLS/RPC; **frontend** ainda agrega por `academies` table em dev (L150–181) |
| 7 | Duas academias | Staff: memberships múltiplos (025); seletor `ActiveCompanyContext` |
| 8 | Conta desativada | Não mapeado de forma única na UI — depende `users` / Auth |
| 9 | Assinatura vencida | `redeem_company_join_code` checa `expires_at`, `payment_status`; componentes trial em `App.tsx` |
| 10 | Convite não ativado | Sem monitoramento Master; convite `invites` expira por data |

**Autenticação ≠ autorização ≠ assinatura:** distinguidos no join RPC e middleware; porém **perfil `user` no React** ainda mistura campos legados (`gymId` único).

**Recuperação de senha:** **BLOQUEADOR** — modal chama `resetPassword` IndexedDB (L229–230 `LoginPage.tsx`, `databaseService.ts` L992+), **não** `auth.resetPasswordForEmail`.

---

## 6. Fase D — Código de convite

### D.1 — Identificação

| Conceito | Implementação |
|----------|----------------|
| Nome comercial | Preview RPC devolve `companyDisplayName` truncado |
| ID interno | `company_id` no JSON da RPC |
| Código público | `companies.join_code` normalizado (`normalize_join_code`) |
| Master code | Separado — **admin**, não aluno (`use_join_code` em 023b) |

Rotação/revogação: `get_owner_join_code`, `rotate_company_join_code` — UI `AcademyJoinCodeAdmin.tsx`.

### D.2 — Primeiro acesso do aluno

| Etapa | Status |
|-------|--------|
| 1 Página primeiro acesso | Sim — `LoginPage` seção Primeiro acesso (037.1) |
| 2 Informar código **antes** de conta | **Não** — código só em `#/academy-join` **pós-login** |
| 3–4 Validar / identificar academia | Sim — `previewCompanyJoinCode` |
| 5–7 E-mail, senha, identidade | Sim — cadastro modal + Auth |
| 8 Confirmar e-mail | Depende config Supabase — **PENDENTE HOSTED** |
| 9–10 Vínculo e acesso | Sim **no código** — `redeem_company_join_code` + links |

### D.3 — Aluno existente

Sim — mesmo fluxo `AcademyJoinPage`; RPC idempotente `already_linked` (023 L137–147).

### D.4 — Controle de vagas

**Backend (023):** `count_company_student_licenses`, `max_licenses`, `FOR UPDATE` na empresa, rate limit.  
**Frontend:** `getCompanyLicenseStats` conta linhas em `company_licenses` — **não substitui** RPC.

Staff: `consumes_seat = false` em `company_memberships` (redeem admin/master).

### D.5 — Segurança

Repositório: rate limit, revogação, concorrência `FOR UPDATE`, mensagens genéricas em parte no preview.  
**Hosted:** **PENDENTE DE VALIDAÇÃO HOSTED** (existência e corpo das funções).

---

## 7. Fase E — Multi-tenant e RLS

| # | Pergunta | Avaliação |
|---|----------|-----------|
| 1 | Admin A vê B? | Deve ser negado por RLS/RPC; dev dashboard lista `academies` — **risco operacional** |
| 2 | Professor só alunos autorizados? | Parcial — permissões em `permissionsService` + staff checks |
| 3 | Aluno só seus dados? | Parcial — guards; treinos ainda IndexedDB em partes |
| 4 | Dois vínculos aluno | Sim — `company_licenses` por empresa |
| 5 | Trocar empresa no frontend? | `setActiveCompanyId` valida links — bypass se RPC falhar = fail-closed parcial |
| 6 | Autorização no backend? | **Desejado** via RPC; listagens ainda usam `.from()` direto |
| 7 | RLS coerente? | Migrations 015–025 endurecem; **Hosted não verificado** |
| 8 | Exceções username? | Reduzidas — `platformAuthorizationService` não usa username para super admin |
| 9 | Tabelas sem RLS | **`invites`** confirmado Hosted histórico — crítico |

---

## 8. Fase F — Assinatura e situação comercial

| Situação | Onde valida |
|----------|-------------|
| Ativa/paga | `companies.status`, `payment_status`; webhook Cakto |
| Trial | `users` / trial services |
| Vencida/bloqueada | join redeem; `AccessBlockChecker`, `App.tsx` trial |
| Capacidade esgotada | RPC redeem `no_available_seats` |
| Pagamento confirmado | Webhook Stripe/Cakto (Edge, service role) |

**Painel Master** altera assinaturas via `gymSubscriptionService` — somente perfil desenvolvedor na UI.

---

## 9. Fase G — E-mail

| Fluxo | Classificação |
|-------|---------------|
| Convite admin (operador Master) | **Não implementado** |
| Confirmação de cadastro | **Implementado, depende config externa** — Supabase SMTP (docs `CORRIGIR_EMAIL_CONFIRMACAO_SUPABASE_RESEND.md`) |
| Recuperação de senha | **Parcialmente implementado / inadequado** — UI usa IndexedDB, não Auth |
| E-mail pós-compra B2B | **Implementado no webhook** — template inline; Edge `send-email` existe mas **sem consumidores TS** (FASE 018) |
| Variáveis (nomes apenas) | `RESEND_API_KEY`, `SEND_EMAIL_INTERNAL_SECRET`, `SUPABASE_SERVICE_ROLE_KEY`, SMTP no painel Auth |

---

## 10. Compatibilidade local × Hosted

Evidências consolidadas de `docs/audits/FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md` (não reexecutadas nesta fase):

| Recurso | Exigido pelo código | Evidência local | Evidência Hosted | Situação |
|---------|---------------------|-----------------|------------------|----------|
| `preview_company_join_code` | `joinCodeService` | `022` | NV / inconclusivo | **PENDENTE HOSTED** |
| `redeem_company_join_code` | `AcademyJoinPage` | `022`/`023` | NV | **PENDENTE HOSTED** |
| `generate_company_join_code` | `cakto-webhook` | `022` | NV | **PENDENTE HOSTED** |
| `get_user_company_links` | `ActiveCompanyContext` | `023`+ | NV | **PENDENTE HOSTED** |
| `get_platform_authorization_context` | `platformAuthorizationService` | `017`+`025` | Parcial histórico | **PENDENTE HOSTED** |
| `link_staff_company_membership` (3 args) | `inviteService` | `025b` | NV | **PENDENTE HOSTED** |
| `companies.join_code` | join flows | `022` | NV | **PENDENTE HOSTED** |
| `public.invites` RLS | staff convites | DDL **não** em 022–025b | RLS **off** (024.10) | **BLOQUEADOR** (se ainda vigente) |
| `schema_migrations` | apply ordenado | 001–025b | Ausente (024.3) | **PENDENTE HOSTED** |

---

## 11. Matriz de prontidão (Fase I)

| Etapa | Recurso | Evidência encontrada | Status | Risco | Pendência |
|-------|---------|----------------------|--------|-------|-----------|
| 1 | Cadastro no Painel Master | Só `AdminDashboard` métricas | **AUSENTE** | Alto | UI provisionamento |
| 2 | Provisionamento | Webhook + `createCompany` | **PARCIAL** | Médio | Idempotência, transação, UI |
| 3 | Convite administrador (operador) | Não existe | **AUSENTE** | Alto | Auth invite + UI Master |
| 4 | Ativação por e-mail | Cakto / Auth confirm | **PARCIAL** | Médio | Diferente do fluxo spec |
| 5 | Login administrativo | `LoginPage` + Supabase | **APROVADO** | Baixo | — |
| 6 | Associação à academia | `redeem_master_code` | **PARCIAL** | Médio | Sem UI clara pós-login |
| 7 | Código de convite | `joinCodeService` + 022 | **PARCIAL** | Alto | **PENDENTE HOSTED** |
| 8 | Primeiro acesso aluno | Login → academy-join | **PARCIAL** | Médio | UX ≠ “código antes da conta” |
| 9 | Identidade individual | Supabase Auth signup | **APROVADO** | Médio | Confirmação e-mail |
| 10 | Controle de vagas | RPC 023 | **PARCIAL** | Alto | Hosted + stats cliente |
| 11 | Isolamento multi-tenant | RPC + RLS locais | **PARCIAL** | **Crítico** | `invites`, listagens diretas |
| 12 | Assinatura/bloqueio | Webhook + redeem checks | **PARCIAL** | Médio | Hosted |
| 13 | Recuperação de senha | IndexedDB reset | **AUSENTE** (cloud) | **Crítico** | Auth reset |

---

## 12. Fase J — Cenário teórico “Academia Exemplo”

| # | Etapa | Código / componente | Implementado? | Hosted? | Resultado |
|---|-------|---------------------|---------------|---------|-----------|
| 1 | Super Admin cadastra academia | **Não encontrado** | Não | — | **Interrompido** |
| 2 | Provisiona empresa | `cakto-webhook` / manual SQL | Parcial (pós-pagamento) | Pendente | Risco |
| 3 | Informa e-mail admin | — | Não | — | **Interrompido** |
| 4 | Admin recebe convite | `sendActivationEmail` (compra) | Parcial | Pendente | Diferente do spec |
| 5 | Ativa e define senha | Signup `LoginPage` + Auth | Parcial | Pendente | Sem invite Auth |
| 6 | Acessa FitCoach.IA | Login | Sim | — | OK |
| 7 | Vê só sua academia | Guards + RPC | Parcial | Pendente | Risco dev views |
| 8 | Compartilha join code | `AcademyJoinCodeAdmin` | Sim (código) | Pendente | Depende RPC |
| 9 | Aluno A primeiro acesso | Login + `#/academy-join` | Sim (código) | Pendente | OK local |
| 10 | Cria conta | `handleSignup` | Sim | — | OK |
| 11 | Vínculo | `redeem_company_join_code` | Sim (repo) | Pendente | Risco prod |
| 12 | Aluno B idem | idem | idem | Pendente | idem |
| 13 | Admin lista alunos | `companyStudentService.listCompanyStudents` | Parcial | Pendente | RLS `company_licenses` |
| 14 | Atualiza vagas | RPC no redeem; UI `getCompanyLicenseStats` | Parcial | Pendente | Contagem cliente |
| 15 | Aluno acessa outra academia | Join + RLS | Deve falhar | Pendente | Teste Hosted |

---

## 13. Bloqueadores

1. **Fluxo Master (cadastro + convite admin) inexistente** — gap de produto e implementação.  
2. **Recuperação de senha não integrada ao Supabase Auth** — impeditivo operacional.  
3. **Join code / migrations 022–025 no Hosted não comprovadas** — adesão aluno em produção **indeterminada**.  
4. **`invites` sem RLS no Hosted (evidência histórica)** — multi-tenant staff **inseguro** até correção.  
5. **Provisionamento webhook não transacional** — empresa sem `join_code` silenciosamente.

---

## 14. Pendências

- Coleta SQL READ-ONLY no Hosted (seção 19).  
- UUIDs `platform_super_admin` antes de políticas 017 (025.1).  
- Unificar listagens admin com `activeCompanyId` (024.8.x).  
- Remover/redirect fluxo legado IndexedDB para operações cloud.  
- Decidir: master code vs convite Auth para owner.

---

## 15. Plano recomendado de correção (prioridade)

| P | Item | Ação sugerida |
|---|------|----------------|
| P0 | Hosted join RPCs + `join_code` | Aplicar 022–023b em staging; validar com SQL §19 |
| P0 | `invites` RLS + grants | Migration dedicada; desabilitar INSERT cliente direto |
| P0 | Esqueci senha | `supabase.auth.resetPasswordForEmail` + redirect URL Vercel |
| P1 | Painel Master provisionamento | UI Super Admin chamando Edge/RPC service (nunca service_role no browser) |
| P1 | Convite admin | `auth.admin.inviteUserByEmail` via Edge + vínculo `company_id` na RPC |
| P1 | Onboarding admin | Tela pós-login para `redeem_master_code` ou auto-link se `owner_id` pré-setado |
| P2 | Idempotência webhook Cakto | Chave `cakto_transaction_id` UNIQUE + retry seguro |
| P2 | Stats vagas | Expor RPC read-only em vez de SELECT agregado no cliente |

---

## 16. Consultas SQL READ-ONLY (validação manual Hosted)

**Não executadas pelo Cursor.** Proprietário: SQL Editor, somente SELECT/catálogo.

```sql
-- H-038-01: RPCs de join code
SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_company_join_code',
    'redeem_company_join_code',
    'generate_company_join_code',
    'get_owner_join_code',
    'rotate_company_join_code',
    'redeem_master_code',
    'get_platform_authorization_context',
    'get_user_company_links',
    'link_staff_company_membership'
  )
ORDER BY 1, 2;

-- H-038-02: Colunas companies (join + comercial)
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'companies'
  AND column_name IN (
    'join_code', 'join_code_version', 'join_code_revoked_at',
    'master_code', 'max_licenses', 'owner_id', 'email',
    'status', 'payment_status', 'expires_at'
  )
ORDER BY column_name;

-- H-038-03: RLS invites
SELECT c.relname, c.relrowsecurity AS rls_on
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'invites';

SELECT policyname, cmd, roles
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'invites';

-- H-038-04: Grants invites (resumo)
SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'invites'
ORDER BY grantee, privilege_type;

-- H-038-05: platform_admin_roles
SELECT to_regclass('public.platform_admin_roles') IS NOT NULL AS exists;

-- H-038-06: Função redeem — flag SECURITY DEFINER
SELECT p.proname,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'redeem_company_join_code';

-- H-038-07: Contagem migrations aplicadas (se tabela existir)
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version DESC
LIMIT 30;
-- Se erro "relation does not exist": registrar que catálogo formal de migrations ausente (evidência 024.3)
```

---

## 17. Arquivos consultados (principais)

`pages/AdminDashboardPage.tsx`, `pages/LoginPage.tsx`, `pages/AcademyJoinPage.tsx`, `pages/StudentManagementPage.tsx`, `pages/ActivationSuccessPage.tsx`, `pages/GymAdminPage.tsx`, `pages/PermissionsManagementPage.tsx`, `pages/CreateDefaultUsersPage.tsx`, `App.tsx`, `components/AcademyJoinCodeAdmin.tsx`, `context/ActiveCompanyContext.tsx`, `services/companyService.ts`, `services/joinCodeService.ts`, `services/masterCodeService.ts`, `services/inviteService.ts`, `services/platformAuthorizationService.ts`, `services/companyStudentService.ts`, `services/databaseService.ts`, `services/studentManagementService.ts`, `hooks/useAuthorizationFlags.ts`, `supabase/functions/cakto-webhook/index.ts`, `supabase/functions/send-email/index.ts`, `supabase/migrations/017_platform_authorization_foundation.sql`, `supabase/migrations/022_join_code_shared_adhesion.sql`, `supabase/migrations/023_join_code_seat_role.sql`, `supabase/migrations/023b_redeem_master_owner_only.sql`, `supabase/migrations/025_multi_tenant_usage_and_platform_links.sql`, `docs/audits/FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md`, `docs/audits/FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md`, `docs/audits/FASE_037_1_ORGANIZACAO_LOGIN.md`, `AGENTS.md`.

---

## 18. Validação final

| Comando | Resultado | Observação |
|---------|-----------|------------|
| `npm run build` | OK | Sem alteração de código nesta fase |
| Testes | Não executados | Última referência 037.1: 106/106 em `services/__tests__` |
| `tsc` | Não executado | Dívida histórica; fora do escopo |

Nenhum arquivo de aplicação, migration, Hosted ou git foi modificado nesta fase.

---

## 19. Conclusão sobre prontidão comercial

O produto **não** está pronto para onboarding de academia real **pelo fluxo operacional descrito na Fase 038**. Existe **trilha alternativa** centrada em **pagamento Cakto**, **master code** e **join code pós-login**, que **pode** funcionar após **apply** das migrations e **correções de segurança** no Hosted — mas isso **não** foi verificado nesta auditoria e **diverge** do processo “Painel Master + convite individual ao administrador”.

**Aguardar autorização expressa do proprietário antes de qualquer Fase 039 (implementação).**