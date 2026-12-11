# FASE IA-A.3.9 — Reconciliação de segurança: `public.users` (Hosted × repositório)

**Data:** 2025-12-09 (UTC-3)  
**Project Ref:** `dbugchiwqwnrnnnsszel` (produção única; **nenhum SQL executado nesta fase**)  
**Modo:** READ-ONLY — cruzamento de evidências IA-A.3.5–3.8, migrations locais e código de aplicação  
**Artefatos criados:** este relatório + `docs/sql/FASE_IA_A39_CONSULTAS_COMPLEMENTARES_READONLY.sql`  
**Não alterado:** código funcional, Edges, migrations aplicadas, Hosted.

---

## 1. Escopo e restrições

| Permitido | Realizado |
|-----------|-----------|
| Ler relatórios, SQL de auditoria e migrations no repositório | Sim |
| Criar relatório Markdown e SQL somente leitura | Sim |
| Executar SQL no Hosted | **Não** |
| Presumir apply de migrations via `schema_migrations` | **Não** |
| Tratar grant como exploração consumada | **Não** |

**Objetivo:** organizar o que está **comprovado no Hosted**, o que está **comprovado só no repo** e o que **permanece desconhecido** para INSERT, UPDATE, DELETE e TRUNCATE em `public.users`, incluindo RLS, grants, triggers e funções auxiliares.

---

## 2. Arquivos e migrations inspecionados

### 2.1 Relatórios e SQL de auditoria

| Artefato | Status |
|----------|--------|
| `docs/audits/FASE_IA_A37_RECONCILIACAO_FINAL_SEGURANCA_HOSTED.md` | Lido |
| `docs/audits/FASE_IA_A38_AUDITORIA_DATA_PERMISSIONS_SECURITY_SETTINGS.md` | Lido |
| `docs/audits/FASE_IA_A35_AUDITORIA_COMPLEMENTAR_HOSTED.md` | Lido |
| `docs/sql/FASE_IA_A37_CONSULTAS_COMPLEMENTARES_READONLY.sql` | Lido |
| `docs/sql/FASE_IA_A35_SUPABASE_READONLY.sql` | Lido |
| `docs/audits/FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md` | Trecho trigger `username` |
| `docs/audits/FASE_040_DIAGNOSTICO_CORRECOES.md` | Trecho `users` |
| `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql` | Bloco G-USR-01 (modelo de coleta) |

### 2.2 Migrations e scripts locais (`users`)

| ID | Arquivo | Relevância |
|----|---------|------------|
| 010 | `010_billing_security_phase1.sql` | Cria `protect_users_billing_columns`; trigger **somente BEFORE UPDATE** |
| 016 | `016_usage_consumption_security.sql` | Estende corpo do trigger |
| 017 | `017_platform_authorization_foundation.sql` | `update_own_profile`; recria trigger + ramo `profile_update` |
| 018 | `018_user_insert_privilege_hardening.sql` | `assert_users_self_service_insert`; trigger **INSERT OR UPDATE**; policy INSERT `auth.uid()=id`; `handle_new_user` |
| 019, 022 | vários | Evoluções do trigger |
| 032 | `032_users_billing_trigger_schema_safe.sql` | `users_row_columns_changed`; corpo JSONB-safe |
| 046 | `046_users_billing_trigger_redeem_safe.sql` | Última versão local do trigger; `redeem_join`; `search_path` em helper |
| 030–052 | BYOK / consent | Gates leem `users.gym_role` / `tenant_role` / `access_blocked` — **não** `data_permissions` |

### 2.3 Políticas RLS (fora da cadeia numerada principal)

- `supabase/rls_policies.sql` — políticas base (own + gym admin SELECT).
- `supabase/migration_corrigir_rls_recursao.sql` — políticas staff (trainer/admin SELECT; admin UPDATE alunos).
- `supabase/migrations/006–008` — histórico; **007** incluiu INSERT `WITH CHECK (true)` (superado localmente por **018**).

### 2.4 Código de aplicação (perfil / JSONB)

- `services/supabaseService.ts` — `saveUserToSupabase` → RPC; mapeamento JSONB.
- `services/platformAuthorizationService.ts` — `updateOwnProfileAllowlisted`.
- `pages/PrivacyPage.tsx`, `context/UserContext.tsx` — toggles e IndexedDB (A38).
- **Sem** `.from('users').update` no TypeScript de produção.

---

## 3. Evidências Hosted utilizadas

| Fonte | Conteúdo usado nesta fase | Limitação |
|-------|---------------------------|-----------|
| **H2/H3** (IA-A.3.4/3.5) | Lista de **18 tabelas sem RLS** — `users` **não** está na lista → RLS **habilitado** para `users` | **Não** cola `relforcerowsecurity`; confirmar **A39-01** |
| **C1** (IA-A.3.5/3.7) | `trg_protect_users_billing_columns`: **habilitado** (`tgenabled = O`), **BEFORE UPDATE**; `update_users_updated_at`: BEFORE UPDATE habilitado | **Não** comprova timing **INSERT** no trigger de billing |
| **A37-02** (informada na instrução da fase 3.9 / consolidada 3.7) | `update_own_profile`: **SECURITY DEFINER**, `search_path=public`, exige `auth.uid()`, atualiza só `id = auth.uid()`, allowlist inclui `data_permissions` e `security_settings` | Corpo completo **não** arquivado no repo como paste; diff byte-a-byte **pendente** |
| **Narrativo políticas** (consolidado auditorias + briefing 3.9) | SELECT próprio; SELECT admin/trainer academia; UPDATE próprio; UPDATE alunos por admin; INSERT pós-auth/trigger | Textos exatos de `USING`/`WITH CHECK` **não** colados nesta fase → **A39-02** |
| **FASE 025** (histórico Hosted) | Trigger Hosted **pode não** proteger `username` como **017** prevê | **PENDENTE** revalidação com **A39-06** vs **017/046** |
| **G-USR-01** (modelo FASE 024.10) | Referência a `authenticated` com **UPDATE** em `users` em auditoria R2 | Resultado **não** anexado à IA-A.3.7 → **A39-03** |

**Não utilizado:** `supabase_migrations.schema_migrations` como prova de apply.

---

## 4. Diagnóstico RLS

### 4.1 Repositório (intenção de desenho)

| Operação | Políticas típicas (scripts locais) | Observação |
|----------|--------------------------------------|------------|
| **SELECT** | Próprio `auth.uid() = id`; gym admin / trainer por `gym_id` + `gym_role` (funções auxiliares ou subquery) | Múltiplas policies **permissivas** podem **somar** acesso (OR) |
| **INSERT** | **018:** `WITH CHECK (auth.uid() = id)`; substitui **007** `WITH CHECK (true)` | INSERT também passa pelo trigger |
| **UPDATE** | Próprio perfil; admin pode atualizar **alunos** da mesma academia (`migration_corrigir_rls_recursao.sql`) | **Sem** policy DELETE documentada nas mesmas fontes |
| **DELETE** | Não há policy explícita nos arquivos foco → negado a papéis sem BYPASSRLS se RLS on | TRUNCATE: papel de tabela + RLS (operação DDL-like; não filtrada por policy de linha) |

### 4.2 Hosted (evidência disponível)

| Afirmação | Estado |
|-----------|--------|
| RLS habilitado em `users` | **CONFIRMADO** (inferência H2: tabela fora do conjunto sem RLS) |
| RLS forçado (`relforcerowsecurity`) | **PENDENTE DE CONFIRMAÇÃO** (A39-01) |
| Conjunto exato de policies | **PENDENTE** (A39-02); narrativa alinhada a SELECT staff + UPDATE own/student admin |
| Ausência de policy DELETE | **NÃO EVIDENCIADO** no paste Hosted |

### 4.3 Papel do RLS vs grants

- Em Supabase/PostgREST, **GRANT** na tabela habilita a *tentativa* da operação; **RLS** filtra linhas.
- **GRANT amplo** + policy UPDATE ampla (ex.: admin atualiza alunos) **não** implica bypass do trigger `BEFORE UPDATE`.
- **GRANT sem RLS** seria catastrófico; aqui RLS está **ligado** (H2), mas **grants efetivos** em `users` **não** foram colados na 3.7 → tratar exposição API como **condicional** até A39-03/04.
- **TRUNCATE** / **REFERENCES** / **TRIGGER** privilege: raramente usados pelo cliente; ainda assim devem constar no inventário A39-03.

---

## 5. Diagnóstico grants

### 5.1 Repositório

- Pacote **010+** documenta filosofia: proteção de colunas sensíveis via **trigger + RPC**, não via REVOKE total em `users` (perfil legível via SELECT próprio).
- **018** não revoga UPDATE/SELECT em massa; reforça INSERT e trigger.

### 5.2 Hosted

| Tipo | Estado |
|------|--------|
| Table grants `anon` / `authenticated` / `service_role` | **PENDENTE** (A39-03) |
| Column grants | **PENDENTE** (A39-04); padrão Supabase costuma ser table-level |
| Evidência histórica `authenticated` + UPDATE | Citada em FASE 024.10 / R2; **não** reconfirmada no pacote IA-A.3.7 |

### 5.3 Separação por operação (avaliação lógica)

| Operação | Filtro primário esperado | Segunda linha de defesa local |
|----------|--------------------------|-------------------------------|
| **SELECT** | RLS (own + staff) | — |
| **INSERT** | RLS `auth.uid()=id` + trigger INSERT (**018**) | `assert_users_self_service_insert` |
| **UPDATE** | RLS + trigger billing | Ramo `profile_update` para RPC; bloqueio colunas privilegiadas |
| **DELETE** | Sem policy → negado | — |
| **TRUNCATE** | Superuser / owner | Fora do caminho PostgREST típico; confirmar grant |

---

## 6. Diagnóstico triggers

### 6.1 Hosted confirmado (C1)

| Trigger | Estado | Timing reportado |
|---------|--------|------------------|
| `trg_protect_users_billing_columns` | Habilitado (`O`) | **BEFORE UPDATE** |
| `update_users_updated_at` (ou equivalente) | Habilitado | **BEFORE UPDATE** |

### 6.2 Repositório (046 / 018)

| Trigger | Timing local |
|---------|--------------|
| `trg_protect_users_billing_columns` | **BEFORE INSERT OR UPDATE** (**018** em diante) |

**Divergência potencial:** se Hosted mantém trigger **apenas UPDATE** (como **010** original), proteção de **INSERT** dependeria só de RLS/policy e de `handle_new_user` — **não** do corpo INSERT do trigger **018**. Classificação: **PENDENTE** (A39-05: flags `is_insert`).

### 6.3 `protect_users_billing_columns` — comportamento local (046)

- **`service_role`:** pass-through.
- **INSERT:** GUCs confiáveis (`auth_profile_provision`, `trusted_user_provision`, …) ou `auth.uid() = NEW.id` + `assert_users_self_service_insert`; senão **EXCEPTION**.
- **UPDATE confiável:** `profile_update`, `redeem_*`, webhooks, etc., com `trusted_uid = NEW.id` (ou `auth.uid()` no ramo profile).
- **UPDATE cliente (default):** bloqueia mudanças em lista `protected_cols` e `username` (exceto via `profile_update` / RPC).
- **Não protege:** `data_permissions`, `security_settings`, campos de perfil “soft” (nome, peso, …) em UPDATE direto permitido pela policy.

### 6.4 `update_users_updated_at`

- Função `update_updated_at_column()` em `schema.sql` — **SECURITY INVOKER** implícito; baixo risco; não substitui controles de autorização.

### 6.5 INSERT via auth

- Local **018:** `handle_new_user` **SECURITY DEFINER** em `auth.users` + GUC `auth_profile_provision`.
- Hosted: política narrativa “INSERT via trigger de autenticação” — **compatível**; existência de `handle_new_user` no Hosted → **PENDENTE** (A39-10 grants / catálogo trigger em `auth`).

---

## 7. Diagnóstico funções auxiliares

| Função | Local | SECURITY | search_path (local) | Grants esperados (local) | Hosted |
|--------|-------|----------|---------------------|--------------------------|--------|
| `protect_users_billing_columns` | 046 | INVOKER (trigger) | `public` | N/A (trigger) | Corpo **PENDENTE** diff A39-06 vs 032/046 |
| `assert_users_self_service_insert` | 018 | INVOKER | `public` | EXECUTE interno | **PENDENTE** A39-07 |
| `users_row_columns_changed` | 032/046 | INVOKER | `public` / typo `publica` em 046 | interno | **PENDENTE** A39-08 |
| `update_own_profile` | 017 | **DEFINER** | `public` | `authenticated` | **COMPATÍVEL** com A37-02 (metadados); definição **PENDENTE** paste |
| `update_updated_at_column` | schema | INVOKER | — | amplo legado | **PENDENTE** A39-11 |

**Nota 046:** `users_row_columns_changed` declara `SET search_path = publica` (possível typo vs `public`) — **divergência local** a corrigir em fase futura, não tratada como Hosted.

---

## 8. Diagnóstico `update_own_profile`

### 8.1 Hosted (A37-02 — briefing consolidado)

- **SECURITY DEFINER**, `search_path=public`.
- Exige `auth.uid()` não nulo.
- `UPDATE ... WHERE id = uid`.
- Allowlist de colunas inclui `data_permissions`, `security_settings`.

### 8.2 Repositório (017)

Alinhado ao Hosted nos pontos acima; JSONB atribuído por substituição:

```sql
data_permissions = CASE WHEN p_fields ? 'data_permissions' THEN p_fields->'data_permissions' ELSE data_permissions END,
security_settings = CASE WHEN p_fields ? 'security_settings' THEN p_fields->'security_settings' ELSE security_settings END,
```

### 8.3 Análise pedida (checklist §5)

| Pergunta | Resposta |
|----------|----------|
| RPC substitui JSONB integralmente? | **Sim** (objeto inteiro quando chave presente) |
| Validação de schema? | **Não** no servidor |
| Limites de tamanho / tipos? | **Não** evidenciados |
| JSONB como autorização RBAC? | **Não** no código TS (A38) |
| Influência em consentimento IA? | Gates **050+** usam `gym_role` / `tenant_role`, **não** estes JSONB; BYOK **ausente** no Hosted |
| UPDATE direto nos JSONB? | **Possível** se policy UPDATE permitir linha e coluna não estiver em `protected_cols` → **P2 integridade**, não elevação RBAC comprovada |
| Coerência RPC × trigger | RPC seta GUC `profile_update` → trigger permite mudanças de perfil mas bloqueia colunas privilegiadas no mesmo UPDATE |
| `username` fora da RPC | Trigger exige `profile_update` para mudar `username` (**017+**); Hosted histórico (**FASE 025**) sugere gap → **PENDENTE** A39-06 |

### 8.4 Cliente

- `saveUserToSupabase` envia JSONB sem validação servidor prévia.
- `PrivacyPage` **não** chama RPC automaticamente (A38) → dessincronia IndexedDB/Hosted.

---

## 9. Diagnóstico JSONB de privacidade

**Fonte principal:** `FASE_IA_A38_AUDITORIA_DATA_PERMISSIONS_SECURITY_SETTINGS.md`.

| Conclusão A38 | Mantida nesta fase |
|---------------|-------------------|
| Preferências UX, não RBAC | **Sim** |
| Sem elevação de privilégio demonstrada | **Sim** — sem ampliar |
| RPC permite JSON arbitrário | **Sim** — reforço P2 |
| Enforcement de flags no app | **Ausente** |

**Cruzamento com `users`:** colunas persistidas no Postgres; leitura via `select('*')` do próprio usuário; staff pode ler linhas de alunos **se** policy SELECT staff aplicar — JSONB expõe preferências, não papéis.

---

## 10. Matriz Hosted × Repositório

| Componente | Evidência Hosted | Evidência local | Compatibilidade | Risco | Pendência |
|------------|------------------|-----------------|-----------------|-------|-----------|
| **RLS enabled** | H2 (fora lista sem RLS) | `ENABLE ROW LEVEL SECURITY` em vários scripts | **CONFIRMADO** | — | `relforcerowsecurity` (A39-01) |
| **Policies** | Narrativa SELECT/UPDATE staff + own | `rls_policies.sql`, `migration_corrigir_rls_recursao.sql`, **018** INSERT | **COMPATÍVEL** (qualitativo) | **P2** se admin UPDATE amplo | A39-02 |
| **Table grants** | R2 histórico UPDATE auth | Sem REVOKE agressivo em **018** | **PENDENTE DE CONFIRMAÇÃO** | **P1** se grants amplos **e** policy fraca | A39-03 |
| **Column grants** | Não colado | Raro | **NÃO EVIDENCIADO** | **P3** | A39-04 |
| **protect_users_billing_columns** | C1: BEFORE **UPDATE**, enabled | **046:** INSERT OR UPDATE | **DIVERGENTE** (timing INSERT) | **P1** se INSERT sem assert no Hosted | A39-05/06 |
| **Corpo trigger vs 046** | Parcial C1 | **046** completo | **PENDENTE** | **P2** billing bypass (R37-08) | A39-06 / A37-08 |
| **update_users_updated_at** | C1 enabled | schema + migrations | **CONFIRMADO** | **P3** | — |
| **assert_users_self_service_insert** | Não colado | **018** | **PENDENTE** | **P1** se INSERT público sem função | A39-07 |
| **users_row_columns_changed** | Não colado | **032/046** | **PENDENTE** | **P2** | A39-08 |
| **update_own_profile** | A37-02 metadados + allowlist | **017** | **COMPATÍVEL** | **P2** JSONB | Diff A39-09 |
| **data_permissions** | Writable via RPC (A37-02) | Mesmo em **017** | **COMPATÍVEL** | **P2** | Enforcement produto |
| **security_settings** | Idem | Idem | **COMPATÍVEL** | **P2** / **P3** | Sync PrivacyPage |
| **DELETE / TRUNCATE** | Não colado | Sem policy DELETE explícita | **NÃO EVIDENCIADO** | **P2** condicional | A39-03 |

---

## 11. Achados classificados

### A39-P1-01 — Proteção de INSERT: divergência timing do trigger (Hosted UPDATE-only vs local INSERT OR UPDATE)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | C1 Hosted: trigger billing **BEFORE UPDATE**; local **018/046:** **INSERT OR UPDATE** |
| **Impacto** | INSERT malicioso ou bug de policy poderia ter superfície diferente no Hosted |
| **Condição** | Hosted **sem** ramo INSERT no trigger **e** policy INSERT permissiva legada |
| **Não comprovado** | Policy INSERT atual no Hosted; corpo exato do trigger |
| **Recomendação futura** | Colar A39-05/06; alinhar Hosted a **018** se divergir |

### A39-P1-02 — Grants de tabela em `users` para `authenticated` (condicional)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | Modelo G-USR-01 + histórico R2; **ausente** paste IA-A.3.7 |
| **Impacto** | Com RLS correto, risco mitigado; com policy admin ampla, UPDATE em linhas de terceiros passa ao trigger |
| **Condição** | GRANT UPDATE + policy `Admins can update gym students` |
| **Não comprovado** | Lista atual de grants |
| **Recomendação futura** | A39-03; revisar necessidade de UPDATE direto vs RPC |

### A39-P2-01 — JSONB `data_permissions` / `security_settings` sem validação servidor

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | **017**, A37-02, A38 |
| **Impacto** | Integridade, LGPD declaratória, documentos JSON grandes |
| **Condição** | Chamada RPC ou UPDATE direto na própria linha |
| **Não comprovado** | Abuso em produção |
| **Recomendação futura** | Check JSONB em `update_own_profile`; enforcement ou sync PrivacyPage |

### A39-P2-02 — Possível gap `username` no trigger Hosted (histórico FASE 025)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | FASE 025 vs **017/046** local |
| **Impacto** | UPDATE direto poderia alterar `username` se policy permitir |
| **Condição** | Trigger Hosted desatualizado |
| **Não comprovado** | Definição atual Hosted |
| **Recomendação futura** | Diff A39-06 |

### A39-P2-03 — Admin academia: UPDATE em alunos + colunas não listadas no trigger

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | Policy local admin UPDATE students; trigger não inclui JSONB em `protected_cols` |
| **Impacto** | Staff com RLS satisfeita poderia alterar preferências JSONB de alunos via API |
| **Condição** | PostgREST UPDATE em linha de aluno |
| **Não comprovado** | Uso real no app; policies exatas no Hosted |
| **Recomendação futura** | Restringir UPDATE staff a RPC; ou WITH CHECK mínimo |

### A39-P2-04 — Dessincronia Privacidade (IndexedDB vs Supabase)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | A38 |
| **Impacto** | Consentimento declarado ≠ dado persistido na nuvem |
| **Condição** | Usuário só usa PrivacyPage |
| **Recomendação futura** | RPC após toggle ou documentar escopo local |

### A39-P3-01 — Múltiplas policies SELECT permissivas (overlap)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | `migration_corrigir_rls_recursao.sql` |
| **Impacto** | Complexidade de auditoria; risco lógico baixo se equivalentes |
| **Recomendação futura** | Consolidar policies |

### A39-P3-02 — Nomenclatura `data_permissions` vs RBAC

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | A38 |
| **Impacto** | Confusão operacional |

**Não classificado como P0/P1 comprovado para `users`:** elevação a `platform_super_admin` / billing via JSONB (não demonstrado).

---

## 12. Evidências ainda pendentes

Executar manualmente `docs/sql/FASE_IA_A39_CONSULTAS_COMPLEMENTARES_READONLY.sql` (blocos **A39-01** a **A39-12**) e sanitizar:

1. `relrowsecurity` / `relforcerowsecurity`  
2. Texto completo das policies (`pg_policies`)  
3. Grants tabela e coluna (incl. DELETE, TRUNCATE, TRIGGER)  
4. Timing INSERT/UPDATE do `trg_protect_users_billing_columns`  
5. `pg_get_functiondef` de `protect_users_billing_columns`, `assert_users_self_service_insert`, `users_row_columns_changed`  
6. Diff `update_own_profile` vs **017**  
7. Existência `handle_new_user` / trigger `auth.users` (Dashboard ou SQL em `auth` se autorizado)

Também pendentes da 3.7: **A37-08** (trigger), **A37-06** parte 2 (definições trigger).

---

## 13. Recomendações para próxima fase (sem implementação)

1. **Coleta A39** completa → atualizar matriz §10 (substituir PENDENTE por CONFIRMADO/DIVERGENTE).  
2. **Alinhar trigger Hosted** à linha **046** (INSERT assert + `redeem_join` + JSONB-safe) após diff e backup.  
3. **Validar username** e colunas billing no Hosted vs **017/046**.  
4. **JSONB:** schema check em `update_own_profile`; sincronizar PrivacyPage com RPC.  
5. **Staff UPDATE:** reduzir a RPC auditadas ou limitar colunas atualizáveis por admin.  
6. **Grants:** revisar se `authenticated` precisa de UPDATE table-wide ou apenas RPC + SELECT filtrado.  
7. **BYOK:** quando apply **050+**, manter gates em `gym_role`/`tenant_role`; não usar `data_permissions` como gate sem desenho explícito.

---

## 14. Veredito técnico

| Dimensão | Veredito |
|----------|----------|
| **Coerência geral Hosted × repo** | **Parcialmente compatível** em RLS on, existência de triggers e desenho `update_own_profile` (A37-02 × **017**); **lacunas** em grants colados, corpo do trigger (**032/046**), timing INSERT e proteção `username` |
| **Proteção INSERT** | **Não confirmada** equivalente a **018** no Hosted até A39-05/07 |
| **Proteção UPDATE** | **Camadas:** RLS + trigger + RPC; colunas privilegiadas **bem cobertas** no repo **046**; JSONB e perfil soft **menos restritos**; política admin **amplia** superfície condicional |
| **DELETE / TRUNCATE** | **Desconhecidos** no paste Hosted; RLS típico nega DELETE cliente sem policy |
| **JSONB privacidade** | **Coerente** com preferências; **sem** RBAC; risco **P2** integridade/sync |
| **Prontidão para correção** | **Somente planejamento** — requer GO + evidência A39 + backup; **não** autoriza apply nesta fase |

**Distinção final:**

- **Comprovado no Hosted:** RLS ativo em `users` (H2); triggers `trg_protect_users_billing_columns` e `update_users_updated_at` habilitados (C1); metadados `update_own_profile` conforme A37-02.  
- **Comprovado no repositório:** cadeia **010→018→032→046**, RPC **017**, políticas staff em scripts, ausência de UPDATE cliente TS, conclusões A38.  
- **Desconhecido:** grants atuais, policies verbatim, byte-a-byte do trigger, `relforcerowsecurity`, DELETE/TRUNCATE grants, exploração efetiva.

---

## 15. Declaração de encerramento (critérios §11)

| Critério | Atendido |
|----------|----------|
| Evidências Hosted e locais organizadas | Sim |
| Divergências registradas explicitamente | Sim |
| Lacunas não tratadas como confirmação | Sim |
| INSERT / UPDATE / DELETE / TRUNCATE avaliados separadamente | Sim |
| Funções auxiliares identificadas | Sim |
| Pendências com SQL READ-ONLY | Sim (`FASE_IA_A39_...sql`) |
| Nenhuma alteração Hosted / código funcional | Sim |

---

*Fase IA-A.3.9 — base para decisão de hardening de `public.users` em fase posterior com GO explícito.*