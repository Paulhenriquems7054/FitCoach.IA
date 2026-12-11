# FASE IA-A.3.4 — Auditoria READ-ONLY de segurança e prontidão (Supabase único)

**Data:** 2025-12-08 (UTC-3)  
**Project Ref alvo:** `dbugchiwqwnrnnnsszel`  
**Decisão vigente:** um único projeto Supabase (produção + desenvolvimento controlado); **sem** staging separado.  
**Modo:** READ-ONLY (repositório + preparação SQL; **sem** execução Hosted pelo Cursor).

**Artefatos:** este relatório + `docs/sql/FASE_IA_A34_SUPABASE_READONLY.sql`  
**Relatórios citados ausentes no repo:** IA-A.2.2, IA-A.2.3, `FASE_IA_A22_*`, `FASE_IA_A23_*` (nomes solicitados na fase — **não encontrados**). Equivalentes próximos: A24 (hardening local), A25 (segurança).

---

## K. Veredito

| Classificação | **BLOQUEADO** (prontidão para implantação BYOK no Hosted) |
|---------------|-----------------------------------------------------------|

**Motivo:** o código local contempla **030→052** e Edges endurecidas, mas **não há evidência Hosted atual** nesta fase. A última evidência SQL colada (**histórica**, 2025-12-07, IA-A.2.1) indica **ausência** de tabelas/RPC **030/031**. Edge deploy, secret `AI_CREDENTIALS_ENCRYPTION_KEY` e pacote **050–052** permanecem **NÃO VERIFICÁVEIS**.

**Interpretação:** **APROVADO COM RESSALVAS** apenas para **planejar** uma janela controlada de apply/deploy **após** inventário H4–H8 no SQL Editor — **não** para declarar produção pronta para BYOK.

---

## A. Identificação do projeto

| Item | Resultado | Evidência |
|------|-----------|-----------|
| Project Ref documentado (produção única) | **CONFIRMADO** | F023 §1b; decisão IA-A.3.4 |
| `supabase/.temp/project-ref` | **CONFIRMADO** = `dbugchiwqwnrnnnsszel` | REPO (arquivo não alterado) |
| `supabase/config.toml` | **AUSENTE** | REPO |
| Código TS com ref fixo | **NÃO APLICÁVEL** — usa `VITE_SUPABASE_*` | REPO |
| Risco link CLI outro ref | **BAIXO** — metadado alinhado ao ref único | REPO |
| Conferência visual Dashboard | **NÃO VERIFICÁVEL** nesta fase | Pendente humano |

**Regra operacional futura:** qualquer `db push`, SQL de escrita ou deploy exige **confirmação explícita** do Project Ref no Dashboard antes da ação.

---

## B. Inventário das migrations locais (58 arquivos)

**Ordem canônica:** `docs/MIGRATIONS_BILLING_ORDER.md`.  
**Datas nos arquivos:** **NÃO APLICÁVEL** (nomes numerados; sem timestamp no nome).  
**Estado local:** todos os arquivos **CONFIRMADOS** no repositório.  
**Estado Hosted:** **NÃO VERIFICÁVEL** (salvo histórico A21 parcial).

### B.1 Sequência BYOK (atenção especial)

| Migration | Objetivo | Dependências | Operações sensíveis | Risco apply | Estado local |
|-----------|----------|--------------|---------------------|-------------|--------------|
| **030** | `user_ai_credentials`, `get_ai_credential_status` | `auth.users` | BYTEA credencial; REVOKE cliente na tabela | Médio | Repo |
| **031** | Rate buckets/inflight; consume/release | 030 | SECURITY DEFINER; só service_role nas tabelas | Médio | Repo |
| **050** | Consentimento + gates + assert access | 030, **017** | Tabelas consent; REPLACE rate helper | Alto | Repo |
| **051** | BYOK em consume; profile_only; REVOKE gate | 031, 050 | REPLACE funções; DELETE buckets | Alto se parcial | Repo |
| **052** | Opt-out titular sem gate aluno | 050, 051 | REPLACE `set_student_ai_individual_consent` | Alto se sem 051 | Repo |

**Conflito de ordem:** numeração **050** após **049** no diretório não exige 032–049 para BYOK, mas **050 exige 017** (`platform_admin_roles`). Aplicar **051** sem **031+050** ou **052** sem **051** é **CRÍTICO**.

### B.2 Matriz resumida (pacote completo)

| Ordem doc | Arquivo | Objetivo (resumo) | Risco |
|-----------|---------|-------------------|-------|
| 0 | `009b_b2b_codes_baseline.sql` | Baseline `b2b_codes` | Baixo se condicional |
| 1–7 | `010`–`016` | Billing, academia, consumo | Alto |
| 3b | `012b_academy_tables_baseline.sql` | Baseline academia | Condicional |
| 8–12 | `017`–`021` | Platform admin, cupons | Alto (DROP em 020b) |
| 13–17 | `022`–`023b` | Join code | Médio–Alto |
| 18–19 | `025`, `025b` | Multi-tenant usage | Alto (DROP RPC legado) |
| 20–23 | `026`–`029` | Provision/join/master claim | Médio |
| 24–25 | `030`, `031` | BYOK + rate | Ver B.1 |
| 26 | `032` | Trigger billing JSONB-safe | Médio |
| 27–28 | `033`, `034` | Bootstrap owner; planos B2B | Médio |
| — | `035_companies_join_code_minimal.sql` | Join code mínimo | Médio |
| 29–42 | `036`–`049` | Painel master, redeem tolerante | Médio |
| 43–45 | `050`–`052` | Consent + fix IA-A.2.6/2.8 | Ver B.1 |
| legado | `001`–`009` | Planos, RLS users, workouts | Alto em DB legado |

**Operações destrutivas (amostra):** `DROP POLICY`/`DROP FUNCTION`/`DROP TRIGGER` em 010, 018, 020b, 025; manutenção `DELETE` em buckets 031/051.

**Inferência:** estado Hosted de **001–049** é **desconhecido** nesta fase; não presumir alinhamento com ordem doc.

---

## C. Inventário Hosted

| Fonte | Situação |
|-------|----------|
| SQL executado nesta fase (Cursor) | **Nenhum** |
| Script preparado | `FASE_IA_A34_SUPABASE_READONLY.sql` (H0–H19) |
| Resultados colados | **Pendente responsável** |

**Evidência histórica (IA-A.2.1, 2025-12-07, mesmo ref presumido):**

| Componente | Resultado histórico | Nota |
|------------|---------------------|------|
| `user_ai_credentials` | `table_exists: false` | HISTÓRICO |
| `ai_proxy_rate_buckets` / `inflight` | `false` | HISTÓRICO |
| `get_ai_credential_status` | `function_exists: false` | HISTÓRICO |
| consume/release rate | `false` | HISTÓRICO |

**Pode estar desatualizado** se houve apply posterior — **revalidar** com H4–H6.

---

## D. Comparação local × Hosted

| Componente | Repositório local | Supabase Hosted | Divergência |
|------------|-------------------|-----------------|-------------|
| Tabelas BYOK (030) | Definidas | HIST: ausentes; atual **NV** | **CRÍTICA** se ainda ausentes |
| Rate 031 | Definidas | HIST: ausentes; **NV** | **CRÍTICA** |
| Consent 050–052 | Definidas | **NV** | **ALTA** |
| RPC `assert_student_ai_individual_access` | 050+ | **NV** | **ALTA** |
| Edge `ai-proxy` gates | Código A29 | Deploy/versão **NV** | **ALTA** |
| Edge `ai-byok-credential` revoke sem profile | A28 | **NV** | **ALTA** |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | Nome doc | **NV** | **ALTA** |
| `VITE_GEMINI_API_KEY` | Ausente/vazio | N/A frontend | **SEM DIVERGÊNCIA** (repo) |

**Legenda divergência:** sem colagem H4–H8, classificação permanece **NÃO VERIFICÁVEL** ou baseada em **HISTÓRICO**.

**Próxima ação:** executar H2–H12, H15–H17; anexar CSV sanitizado; atualizar matriz.

---

## E. Auditoria BYOK (código local + Hosted)

### E.1 Matriz de autorização pretendida vs sustentação

| Perfil | Usar IA | Revogar credencial | Evidência local | Evidência Hosted |
|--------|---------|-------------------|-----------------|------------------|
| Aluno elegível + consent + BYOK | SIM | SIM | Edge `assertStudentAiIndividualAccess` + proxy | **NV** |
| Aluno sem consentimento | NÃO | SIM (opt-out 052) | RPC 052; cliente | **NV** |
| Ex-aluno | NÃO | SIM | 052 opt-out; revoke Edge L83–85 | **NV** |
| PT / professor / admin academia | NÃO | N/A credencial individual | profile gate 051 | **NV** |
| Super Admin / Developer | NÃO | N/A | gate 051 | **NV** |
| Anon | NÃO | NÃO | `requireAuthenticatedUser` | **NV** |

**Não inferir** segurança Hosted a partir de Jest local (A29).

### E.2 Consentimento (repo)

| Critério | Repo | Hosted |
|----------|------|--------|
| Persistência | Tabelas 050 | **NV** |
| `auth.uid()` | RPC SECURITY DEFINER 050/052 | **NV** |
| Histórico eventos | `student_ai_individual_consent_events` | **NV** |
| Opt-out titular | 052 | **NV** |

### E.3 BYOK (repo)

| Critério | Repo | Hosted |
|----------|------|--------|
| Isolamento por JWT `user.id` | Edges | **NV** |
| AES-256-GCM | `byok_crypto.ts` | **NV** (secret) |
| ciphertext/iv separados | migration 030 | **NV** |
| Sem fallback global frontend | `vite.config.ts`, `env.example` | **CONFIRMADO** repo |
| Rate `byok_*` | 051 consume | **NV** |

### E.4 Proxy IA (repo)

| Critério | Repo |
|----------|------|
| JWT obrigatório | **CONFIRMADO** (`auth.ts`) |
| Sem `apiKey` no body proxy | **CONFIRMADO** |
| Gate consent+BYOK | **CONFIRMADO** (`ai-proxy` L88+) |
| Sem débito B2B no proxy | **CONFIRMADO** (sem refs consume academia no `ai-proxy`) |
| release inflight | **CONFIRMADO** (`ai-proxy` try/finally) |

---

## F. Edge Functions

### F.1 Inventário local

| Slug | Arquivo | Secrets (nomes) |
|------|---------|-----------------|
| `ai-proxy` | `supabase/functions/ai-proxy/index.ts` | `AI_CREDENTIALS_ENCRYPTION_KEY`, `SUPABASE_*`, `APP_URL` |
| `ai-byok-credential` | `supabase/functions/ai-byok-credential/index.ts` | Idem |
| `cakto-webhook` | `cakto-webhook/index.ts` | `CAKTO_WEBHOOK_SECRET`, service_role |
| `stripe-webhook` | `stripe-webhook/index.ts` | Stripe secrets |
| `create-checkout-session` | idem | Stripe, anon |
| `get-checkout-session` | idem | Stripe |
| `check-subscription-renewals` | idem | `RENEWAL_CHECK_TOKEN` |
| `platform-provision-gym-admin` | idem | Supabase padrão |
| `send-email` | idem | e-mail providers |

**CORS:** `_shared/cors.ts` — `APP_URL` ou `*`.

### F.2 Checklist Dashboard (manual)

| Edge Function | Presente Hosted | Versão/atualização | Evidência |
|---------------|-----------------|-------------------|-----------|
| `ai-proxy` | **NÃO VERIFICÁVEL** | **NÃO VERIFICÁVEL** | Pendente |
| `ai-byok-credential` | **NÃO VERIFICÁVEL** | **NÃO VERIFICÁVEL** | Pendente |

---

## G. Secrets e variáveis (somente nomes)

| Nome | Doc | Código | Necessário BYOK | Hosted |
|------|-----|--------|-----------------|--------|
| `AI_CREDENTIALS_ENCRYPTION_KEY` | env.example | `byok_crypto.ts` | Sim | **NV** |
| `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | env.example | byok_crypto | Opcional | **NV** |
| `VITE_SUPABASE_URL` / `ANON_KEY` | env.example | supabaseService | Sim (app) | Config deploy |
| `VITE_GEMINI_API_KEY` | Removida | vite empty | **Não** | **CONFIRMADO** repo |
| `CAKTO_WEBHOOK_SECRET` | env.example | cakto-webhook | Billing | **NV** |
| `STRIPE_*` | env.example | stripe edges | Billing | **NV** |
| `APP_URL` | env.example | cors, checkout | Sim (CORS staging/prod URL) | **NV** |

---

## H. Backup e recuperação

| Item | Resultado |
|------|-----------|
| Política backup Supabase (Dashboard) | **NÃO CONFIRMADO** (sem evidência anexada) |
| Retenção PITR | **NÃO VERIFICÁVEL** |
| Procedimento doc no repo | Menção genérica “restaurar backup” em `MIGRATIONS_BILLING_ORDER.md` |
| Rollback migration isolada | **Não** recomendado restore completo como padrão (A25); preferir backup pré-janela + scripts reversos onde existirem |
| Backup offline da chave BYOK antes de rotate | Recomendação A25 — **NÃO CONFIRMADO** operacionalmente |

**Rollback por migration BYOK (planejamento):**

| Migration | Reversível | Nota |
|-----------|------------|------|
| 030 | Parcial | DROP table perde credenciais armazenadas |
| 031 | Parcial | DROP rate tables |
| 050–052 | Funções | REPLACE/DROP funções; dados consent |

---

## I. Riscos — desenvolvimento no projeto único

| Controle (proposta, não implementado) | Objetivo |
|---------------------------------------|----------|
| Contas `@teste` / magic link dedicadas | Evitar PII real em testes |
| Janela de manutenção + comunicação | Apply 030–052 |
| Mock Gemini em testes; chaves Google **test** opcionais | Custo/zero impacto alunos |
| Desabilitar/sandbox e-mail (Resend) em testes Edge | Evitar notificação real |
| Checklist ref antes de CLI | Já alinhado ao ref único |
| Não rodar webhooks Cakto live contra payloads de teste em massa | Billing |
| Backup Dashboard antes da janela BYOK | Contenção |

---

## J. Matriz de prontidão

| Área | Critério | Resultado |
|------|----------|-----------|
| Identidade | Projeto `dbugchiwqwnrnnnsszel` | **CONFIRMADO** (repo; Dashboard pendente) |
| Migrations | Local × Hosted | **DIVERGENTE** (histórico) / **NV** (atual) |
| Banco | Estrutura BYOK | **NÃO VERIFICÁVEL** |
| RLS | BYOK isolamento | **NÃO VERIFICÁVEL** |
| RPCs | Permissões BYOK | **NÃO VERIFICÁVEL** |
| BYOK | Stack completa | **AUSENTE** (hist.) / **NV** |
| Consentimento | 050–052 | **NÃO VERIFICÁVEL** |
| Edge Functions | Versões | **NÃO VERIFICÁVEL** |
| Secrets | `AI_CREDENTIALS_ENCRYPTION_KEY` | **NÃO VERIFICÁVEL** |
| Backup | Recuperação | **NÃO CONFIRMADO** |
| Testes | Estratégia segura | **CONFIRMADO** (planejamento A29 + mocks) |
| Produção | Risco operacional | **NÃO CONFIRMADO** controlado até inventário |

---

## L. Plano — próxima fase recomendada

1. **Responsável:** confirmar ref no Dashboard = `dbugchiwqwnrnnnsszel`.  
2. Executar `FASE_IA_A34_SUPABASE_READONLY.sql` (H0→H19), exportar resultados **sem PII**.  
3. Checklist Dashboard: Edges `ai-proxy`, `ai-byok-credential`; secret BYOK **Presente/Ausente**.  
4. **Fase IA-A.3.5 (ou GO explícito):** comparar H4/H6 com repo; decidir janela controlada para apply **030→031→050→051→052** + deploy Edges + secret **novo** (se ausente).  
5. Testes com contas controladas; **sem** alunos reais.  
6. Auditoria READ-ONLY pós-apply.

---

## Riscos classificados

| ID | Risco | Sev. |
|----|-------|------|
| A34-P0-01 | Deploy BYOK/Edges sem schema 050–052 alinhado | P0 |
| A34-P0-02 | Apply parcial (050 sem 051/052) em produção | P0 |
| A34-P1-01 | Hosted desatualizado vs repo (histórico 030/031 ausentes) | P1 |
| A34-P1-02 | Secret BYOK ausente ou rotacionado sem backup | P1 |
| A34-P1-03 | Testes destrutivos ou com PII real no único projeto | P1 |
| A34-P2-01 | Edge Hosted versão antiga (sem gates A24+) | P2 |
| A34-P2-02 | Backup/rollback não documentado operacionalmente | P2 |
| A34-P3-01 | Docs Vercel legados citam Gemini global | P3 |

---

## 15. Declaração obrigatória de encerramento

| Afirmação | Sim |
|-----------|-----|
| Nenhuma migration aplicada | ✓ |
| Nenhum SQL de escrita no Hosted | ✓ |
| Nenhuma RPC de escrita executada | ✓ |
| Nenhuma Edge implantada | ✓ |
| Nenhum secret criado/alterado | ✓ |
| Nenhum usuário Auth modificado | ✓ |
| Nenhuma chamada Gemini real | ✓ |
| Nenhum backup/restore executado | ✓ |
| `.env` / `.env.local` não lidos | ✓ |
| Código funcional não alterado | ✓ |
| Nenhum commit/push | ✓ |

**Esta fase não autoriza qualquer alteração no Supabase Hosted.**

*IA-A.3.4 — aguardar evidências H4–H8 coladas pelo responsável para reclassificar prontidão BYOK.*