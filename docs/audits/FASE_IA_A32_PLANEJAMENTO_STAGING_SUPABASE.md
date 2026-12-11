# FASE IA-A.3.2 — Planejamento técnico: criação de ambiente Supabase Staging

**Data:** 2025-12-08 (UTC-3)  
**Modo:** Auditoria e planejamento READ-ONLY  
**Produção (único Hosted operacional):** `dbugchiwqwnrnnnsszel` — **não** usar como staging.  
**Complemento:** `FASE_IA_A32_INVENTARIO_AMBIENTES_E_DEPENDENCIAS.md`

---

## H. Veredito

| Classificação | **APROVADO PARA PLANEJAMENTO** |
|---------------|-------------------------------|

O repositório contém migrations **030–052**, Edges BYOK e cliente alinhados ao modelo IA individual. **Ainda impede validação real:** (1) **não existe** segundo projeto Supabase documentado; (2) estado exato do schema em produção **não foi inventariado** nesta fase (e **não deve** ser usado como alvo BYOK); (3) muitas referências operacionais apontam URL de **produção** em docs/scripts.

**Criação e validação do staging** permanecem **bloqueadas** até Gate A (`FASE_023_STAGING_IDENTIFICATION.md` §1) e GO humano — isso não invalida o plano; define a sequência obrigatória.

---

## A. Diagnóstico atual

### A.1 Estrutura

- App **Vite + React** com roteamento hash; dados mistos **IndexedDB** + **Supabase**.
- Backend principal: **Postgres + RLS + RPC** no Supabase; lógica sensível em **Edge Functions** (webhooks billing + BYOK).
- **Sem** `supabase/config.toml` versionado — provisioning futuro via Dashboard + CLI link manual.

### A.2 Ambientes hoje

| Ambiente | Status | Evidência |
|----------|--------|-----------|
| **Produção** | Project ref `dbugchiwqwnrnnnsszel`; URL pública documentada | `FASE_023`, `FASE_023_C1_3` |
| **Staging** | **Inexistente** (não registrado) | `FASE_023_STAGING_IDENTIFICATION.md` |
| **Local dev** | `npm run dev` → porta 3000; Supabase via `VITE_SUPABASE_*` (arquivo local **não inspecionado**) | `package.json`, `env.example` |
| **Vercel** | Build `dist`; variáveis por ambiente no painel | `vercel.json`, `env.example` L63–75 |

Metadado CLI `supabase/.temp/project-ref` = ref **produção** → risco de `db push` / link acidental (**P1**).

### A.3 Referências fixas ao projeto atual

- **Código aplicacional:** nenhum ref hardcoded (somente env).
- **Docs, SQL de exemplo, scripts PowerShell, webhooks Cakto:** numerosas URLs com `dbugchiwqwnrnnnsszel` — ver inventário §2.
- **Região provável do projeto atual:** hostname pooler em metadado local sugere **AWS us-east-2** — **confirmar** no Dashboard General ao criar staging (preferir **mesma região** para latência/comparabilidade operacional, não obrigatório para BYOK).

### A.4 Estado BYOK no Hosted

**Não verificável nesta fase.** Histórico `FASE_IA_A21`: tabelas/RPC 030/031 ausentes no projeto então consultado — **não inferir** estado atual de produção.

---

## B. Arquitetura recomendada

```
┌─────────────────────┐     ┌─────────────────────┐
│  Vercel Production  │     │  Vercel Staging     │
│  VITE_SUPABASE_*    │     │  VITE_SUPABASE_*    │
│  (ref PROD)         │     │  (ref STAGING novo) │
└──────────┬──────────┘     └──────────┬──────────┘
           │                           │
           ▼                           ▼
┌─────────────────────┐     ┌─────────────────────┐
│ Supabase PRODUÇÃO   │     │ Supabase STAGING    │
│ dbugchiwqwnrnnnsszel│     │ ref ≠ prod          │
│ dados reais         │     │ dados sintéticos    │
│ webhooks Cakto/     │     │ webhooks teste ou   │
│ Stripe live         │     │ desligados          │
│ AI_CREDENTIALS_KEY  │     │ chave NOVA BYOK     │
│ Edges prod          │     │ Edges staging       │
└─────────────────────┘     └─────────────────────┘
```

### B.1 Identificação do futuro staging

| Item | Recomendação |
|------|----------------|
| Nome no Dashboard | `FitCoach.IA Staging` (ou padrão org: `fitcoach-ia-staging`) |
| Marcação | Tag interna + **ref** em `FASE_023_STAGING_IDENTIFICATION.md` **imediatamente** após criação |
| Região | Alinhar à produção após confirmação visual (us-east-2 provável) |
| URL | `https://<staging-ref>.supabase.co` — registrar só após criação manual |

### B.2 Separação obrigatória

| Dimensão | Produção | Staging |
|----------|----------|---------|
| Project ref | `dbugchiwqwnrnnnsszel` | **Diferente** |
| `VITE_SUPABASE_URL` / anon | Vercel **Production** | Vercel **Preview** ou projeto/deploy staging |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | Valor prod | **Gerar novo** (32 bytes, base64) |
| Usuários Auth | Clientes reais | `@staging.fitcoach.test` ou magic link teste |
| Cakto | URL prod em docs | **Não** reutilizar webhook prod; usar sandbox ou skip |
| Gemini | Chaves titulares reais | Chaves **teste** ou validação só com **mock** em CI |
| Cópia de dados | — | **Proibida** sem política de anonimização e GO |

### B.3 Edge Functions

**Mínimo BYOK / IA-A:** deploy `ai-proxy`, `ai-byok-credential` **após** migrations 030+031+050+051+052 e secret BYOK.

**Opcional staging inicial (billing):** adiar `cakto-webhook`, `stripe-webhook`, `check-subscription-renewals` até existir política de pagamentos teste.

**CORS:** `APP_URL` no staging = URL exata do frontend staging (evita `*` em homologação com JWT).

---

## C. Migrations

### C.1 Estratégia para projeto staging **novo**

1. **Não** restaurar backup de produção como atalho (risco PII, billing, chaves BYOK incompatíveis com nova `AI_CREDENTIALS_ENCRYPTION_KEY`).
2. Banco **vazio** (projeto Supabase recém-criado).
3. Aplicar migrations na ordem de `MIGRATIONS_BILLING_ORDER.md`, respeitando baselines condicionais:
   - **009b** se `b2b_codes` ausente
   - **012b** se tabelas academia/planos ausentes
4. Para foco **IA BYOK**, o caminho mínimo ainda exige **017** antes de **050** (`platform_admin_roles`).
5. Sequência BYOK obrigatória: **030 → 031 → 050 → 051 → 052** (nunca 052 sem 051; nunca 051 sem 050/031).

### C.2 Estratégia se staging fosse “réplica schema” (não recomendado na 1ª fase)

Replay incremental contra snapshot seria necessário só com inventário READ-ONLY completo da produção — **fora do escopo** IA-A.3.2 e **alto risco** sem DBA.

### C.3 Validação pós-apply (futuro, autorizado)

- Executar `docs/sql/FASE_IA_A31_STAGING_READONLY.sql` no ref staging.
- Comparar resultados com matriz do inventário A32 §8.
- **Não** usar `schema_migrations` como prova única.

### C.4 Backup

- Antes de qualquer apply futuro em staging: backup Dashboard ou `pg_dump` (GO DBA).
- Produção: **intocada** durante todo ciclo staging.

Matriz detalhada: ver documento de inventário §8.

---

## D. BYOK — requisitos e testes

### D.1 Componentes

| Camada | Artefato |
|--------|----------|
| DB 030 | `user_ai_credentials`, `get_ai_credential_status` |
| DB 031 | Rate buckets/inflight, RPC consume/release |
| DB 050–052 | Consent, `assert_student_ai_individual_access`, profile gates, opt-out titular |
| Edge | `ai-byok-credential`, `ai-proxy` |
| Cliente | `byokCredentialService`, `studentAiConsentService`, `invokeAiWithPolicy`, `aiGatewayService`, `AiCredentialsPage` |

### D.2 Regras comerciais (staging deve espelhar)

- Só aluno elegível + consentimento + BYOK → `ai-proxy`.
- **Sem** cotas academia/companies para IA individual; **sem** débito `company_monthly_usage` no fluxo BYOK planejado.
- Super Admin / Developer / staff **bloqueados** no gate (051).
- **Sem** `VITE_GEMINI_API_KEY`; **sem** fallback chave global no frontend (`vite.config.ts`).
- Revogar consentimento e credencial **sem** exigir elegibilidade de aluno no opt-out/revoke Edge (052 + `ai-byok-credential` revoke).

### D.3 Testes planejados (mocks — sem Gemini real)

| # | Persona | Resultado esperado |
|---|---------|-------------------|
| 1 | Aluno elegível + consent + BYOK | `ai-proxy` 200 (ou mock upstream) |
| 2 | Aluno sem consentimento | Bloqueio consent |
| 3 | Aluno sem credencial | `BYOK_NOT_CONFIGURED` |
| 4 | `access_blocked` | Negado |
| 5 | Ex-aluno (papel alterado) | Sem IA individual; **opt-out/revoke permitido** |
| 6 | Personal trainer | `STUDENT_PROFILE_REQUIRED` |
| 7 | Professor | Idem |
| 8 | Admin academia | Idem |
| 9 | Super Admin | Plataforma negada |
| 10 | Developer (`users.role`) | Negado |
| 11 | Anon | 401 / sem RPC |
| + | Revogar consent + credencial | Teardown local + RPC 052; Edge revoke sem profile gate |

Ferramentas: suítes Jest existentes + futuros testes integrados com Auth staging e **mock** `gemini_rest` / `functions.invoke`.

### D.4 Riscos BYOK pendentes

| ID | Risco | Sev. |
|----|-------|------|
| A32-P1-01 | Apply parcial 050/051/052 vs código Edges | P1 |
| A32-P1-02 | Reutilizar `AI_CREDENTIALS_ENCRYPTION_KEY` de prod | P1 |
| A32-P2-01 | `usageLimitService` fail-open em erro técnico (voz legado) — não confundir com BYOK, mas manter consciência em testes mistos | P2 |
| A32-P2-02 | Documentação Vercel antiga sugere Gemini global | P2 |

---

## E. Plano de execução futura (sem comandos destrutivos nesta fase)

| Etapa | Ação | Responsável | Pré-requisito / autorização |
|-------|------|-------------|-----------------------------|
| 1 | Criar projeto Supabase **novo** no Dashboard | Owner Supabase | Decisão produto + orçamento |
| 2 | Registrar ref em `FASE_023_STAGING_IDENTIFICATION.md` | Release/DBA | Evidência captura Dashboard |
| 3 | Configurar Auth (Site URL, redirects) para localhost + URL staging | DBA | URLs conhecidas |
| 4 | Inventário READ-ONLY Hosted | DBA | `FASE_IA_A31_STAGING_READONLY.sql` |
| 5 | Gap analysis schema vs repo | Eng + DBA | Resultados A31 |
| 6 | GO formal apply migrations (pacote definido) | Release + DBA | Gate B–L 023 / ticket |
| 7 | Apply migrations ordenadas (staging only) | DBA | Backup staging |
| 8 | Configurar secrets (BYOK key **nova**) | DBA | Passo 7 OK |
| 9 | Deploy Edges `ai-byok-credential`, `ai-proxy` | Eng | Passo 8 |
| 10 | Vercel Preview vars `VITE_SUPABASE_*` staging | Eng | Passo 1 |
| 11 | Usuários sintéticos por papel | QA | Auth staging |
| 12 | Testes gates + mocks Gemini | QA/Eng | Passos 9–11 |
| 13 | Auditoria READ-ONLY pós-implantação | Auditoria | Checklist A31 |
| 14 | GO promoção produção (separado) | Comitê release | Staging verde + IA-A.29 critérios |

**Produção (`dbugchiwqwnrnnnsszel`):** nenhuma etapa acima até fase de promoção **explicitamente** aprovada e distinta.

---

## F. Pendências humanas (Dashboard Supabase)

1. Criar organização/projeto staging.
2. Copiar **anon** e **service_role** apenas em cofre interno (não no chat).
3. Auth → URL configuration.
4. Edge Functions → Secrets (lista no inventário §3.2).
5. Deploy das funções a partir do repo (quando autorizado).
6. (Opcional) Desabilitar e-mail produção em staging ou usar provedor sandbox.
7. Preencher `FASE_023_STAGING_IDENTIFICATION.md` e atualizar gate A em `FASE_023_B3_3`.
8. Revisar scripts/docs que ainda citam URL prod antes de treinar equipe em staging.

---

## G. Riscos classificados

| ID | Descrição | Sev. | Mitigação planejada |
|----|-----------|------|---------------------|
| A32-P0-01 | Apply experimental SQL/migrations em **produção** por confusão de ref | P0 | Bloqueio C1.3; checklist ref antes de CLI; staging ref documentado |
| A32-P1-01 | Frontend staging apontando `VITE_SUPABASE_URL` prod | P1 | Vercel env por ambiente; banner dev com ref mascarado |
| A32-P1-02 | Webhook Cakto/Stripe teste batendo prod | P1 | URLs separadas; não cadastrar staging na Cakto live |
| A32-P1-03 | Pacote migration incompleto BYOK | P1 | Ordem 030–052 + SQL heurístico A31 |
| A32-P2-01 | `supabase link` local = prod | P2 | Segundo clone ou `project-ref` staging documentado |
| A32-P2-02 | Restore backup prod → staging | P2 | Política proibida salvo anonimização |
| A32-P3-01 | `DEPLOY_VERCEL.md` desalinhado BYOK | P3 | Atualizar doc em fase posterior (fora A3.2) |

---

## 10. Respostas aos 10 objetivos (§2 do prompt)

1. **Segundo projeto:** criar via Dashboard Supabase; registrar ref; ver §B e §E.
2. **Reproduzir:** Auth URLs, RLS/RPC do repo (migrations), Edges, secrets **nomes** iguais, valores **novos**.
3. **Diferenciar:** refs, chaves, usuários, webhooks pagamento, APP_URL, chave BYOK, dados.
4. **Migrations sem perder dados prod:** **não tocar prod**; staging greenfield + ordem `MIGRATIONS_BILLING_ORDER.md`.
5. **Auth/RLS/RPC/Edges:** apply schema no staging; deploy Edges; JWT verify mantido.
6. **Secrets:** inventário §3.2; BYOK key independente.
7. **Evitar frontend → prod:** Vercel separation + `demoSeedGuard` bloqueia seed em `*.supabase.co`.
8. **Testar BYOK sem custo:** Jest + mock Gemini; chaves teste Google opcionais em staging.
9. **Não afetar usuários reais:** projeto Auth separado; sem webhooks live.
10. **Promoção:** pipeline §E etapa 14; diff migrations staging vs prod com inventário read-only prod **antes** de qualquer prod apply.

---

## 11. Declaração obrigatória de encerramento (IA-A.3.2)

- Nenhum projeto Supabase foi criado.  
- Nenhuma conexão remota foi alterada.  
- Nenhum SQL foi executado no Hosted.  
- Nenhuma migration foi aplicada.  
- Nenhuma Edge Function foi implantada.  
- Nenhum secret foi criado ou alterado.  
- Nenhuma chamada real à Gemini foi realizada.  
- Nenhum dado de produção foi copiado.  
- Nenhum commit ou push foi realizado.  
- Nenhum arquivo funcional foi alterado.  
- **Somente** os documentos autorizados foram criados:
  - `docs/audits/FASE_IA_A32_PLANEJAMENTO_STAGING_SUPABASE.md`
  - `docs/audits/FASE_IA_A32_INVENTARIO_AMBIENTES_E_DEPENDENCIAS.md`

---

*Planejamento IA-A.3.2 — aguardar criação manual do projeto staging e execução da IA-A.3.1 no ref correto antes de qualquer apply.*