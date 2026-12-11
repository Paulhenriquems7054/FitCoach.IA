# FASE 040.1 — Reconciliação das evidências Hosted (auditoria H-039.1)

**Data:** 2026-12-03  
**Modo:** documentação only — **Cursor não executou SQL no Hosted**

## Proveniência das evidências

| Código fonte | Significado |
|--------------|-------------|
| **H-039.1-M** | Resultado obtido **manualmente** no SQL Editor (blocos `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`) e analisado na consolidação 039.1 — **não** havia ficheiro `FASE_039_1_*.md` no repositório até esta fase |
| **SEC-025** | Achados SEC-01–07 em [FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md](./FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md) (“evidência fornecida pelo responsável”) |
| **024.10** | [FASE_024_10…](./FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md) — `invites` B-04/B-05 |
| **024.4** | `validate_master_code` com EXECUTE `anon` (histórico Hosted) |
| **L-repo** | Definição apenas no repositório — **não** prova estado Hosted sem consulta H-039 |
| **P** | Pendente revalidação ou lacuna no material arquivado |

**Leitura obrigatória:** grant `EXECUTE` **não** implica exploração comprovada; `SELECT` com RLS on **não** implica leitura irrestrita (filtro por policy).

---

## Tabela de evidências

| ID | Objeto analisado | Resultado confirmado | Impacto | Gravidade | Pendências |
|----|------------------|----------------------|---------|-----------|------------|
| EV-01 | `public.invites` — RLS | **RLS desabilitado**; **0** policies (`relrowsecurity = false`) | DML não filtrado por linha | **CRÍTICO** | Reconfirmar data (024.10 + H-039-07) |
| EV-02 | `public.invites` — grants | `anon`, `authenticated`, `service_role`: SELECT, INSERT, UPDATE, DELETE, TRUNCATE, TRIGGER, REFERENCES (`is_grantable = NO` ≠ sem privilégio) | PostgREST / API expõe convites cross-tenant | **CRÍTICO** | TRUNCATE não coberto por RLS |
| EV-03 | `public.invites` — schema | Colunas: `id`, `academy_id`, `created_by_user_id`, `invited_role`, `code`, `status`, `expires_at`, `created_at`; CHECK `student` \| `personal` | Alinha com `inviteService` / CHECK Hosted | MÉDIO | DDL não versionado no repo |
| EV-04 | `public.academies` | Tabela **presente** no Hosted (H-039-12); RLS/policies/grants **não** consolidados neste arquivo com linha a linha | Dashboard `AdminDashboardPage` SELECT | MÉDIO | Export completo H-039-12 `academies` |
| EV-05 | `public.companies` — RLS/policies | RLS **habilitado**; policy **“Admins can manage companies”** com `username` ∈ {`dev123`, `Desenvolvedor`, `Administrador`} (SEC-04) | Escalação via UPDATE `username` | **CRÍTICO** | Migrar para `platform_admin_roles` |
| EV-06 | `public.companies` — grants | Grants de tabela conforme coleta H-039-09 (não repetido aqui linha a linha) | Leitura/escrita condicionada a policies | ALTO | Cruzar com policies username |
| EV-07 | `public.company_licenses` — RLS | **RLS habilitada** (H-039-04 / H-039.1) | Leitura filtrada por policy | INFORMATIVO | `FORCE RLS` não verificado |
| EV-08 | `public.company_licenses` — policies | **“Company admins can view licenses”**: `owner_id = auth.uid()` **OU** `gym_role = admin` + `gym_id = company_id`; **“Users can view own license”**: `user_id = auth.uid()` (corpo legado `migration_criar_companies_licenses.sql`; confirmado Hosted H-039.1) | Admin legado e titular leem linhas permitidas; não prova isolamento entre academias sem checar `gym_id` | MÉDIO | Substituir critério `gym_id` por membership |
| EV-09 | `public.company_licenses` — grants | Grants client conforme H-039-04; escrita cliente **não** deve ser necessária | INSERT/UPDATE indevido se grant amplo | ALTO | REVOKE write client se existir |
| EV-10 | `public.app_settings` | RLS on; SELECT público; UPDATE qualquer `authenticated`; tabela vazia na evidência SEC-05 | Config futura alterável por qualquer login | ALTO | Policy restritiva |
| EV-11 | `public.user_subscriptions` | RLS on; policy SELECT só próprio `user_id`; **sem** policies INSERT/UPDATE/DELETE; grants DML+TRUNCATE a `anon`/`authenticated` | Cliente pode mutar se grant efetivo | **CRÍTICO** | REVOKE + não assumir RLS cobre TRUNCATE |
| EV-12 | `public.student_academy_links` | RLS conforme 013 no desenho; índice **`idx_student_academy_one_active`** em `(student_user_id) WHERE status = 'active'` **presente** (H-039.1) | **No máximo um** vínculo `active` global por aluno — **impede** multi-academia no modelo 013 | **ALTO** | Plano M-5 antes de remover índice |
| EV-13 | `student_academy_links` — constraints | UNIQUE por subscription/user conforme baseline 012b/013 (detalhe em migrations; H-039-12) | Colide com `company_memberships` multi-vínculo | ALTO | Inventário de links ativos |
| EV-14 | `redeem_academy_activation_code` / `get_student_academy_access` | **Presentes** no Hosted (modelo 013); app local redireciona adesão aluno para join code (024 stub no repo) | Dois caminhos de adesão coexistem | ALTO | Corpo redeem no Hosted vs 024 |
| EV-15 | `preview_academy_activation_code` | Existe no catálogo legado 013 | Preview par 013 | MÉDIO | stub vs completo |
| EV-16 | `preview_company_join_code`, `redeem_company_join_code`, `company_memberships`, `join_code_*`, `company_monthly_usage` | **Ausentes** no Hosted (SEC-025 + H-039-01 esperado) | App 022–025 **incompatível** com produção atual | **CRÍTICO** | Apply staging 022–025b |
| EV-17 | `verificar_limite_antes_uso` | Hosted: **Invoker**, 3 args, `p_user_id` sem `auth.uid()` obrigatório; EXECUTE amplo (SEC-07) | Consulta/reset para terceiros se RLS de `users` permitir | **CRÍTICO** | Apply 025 (4 arg + DEFINER) |
| EV-18 | `academy_consume_usage` | **Ausente** no Hosted (SEC-025) | Débito transacional academia quebrado | **CRÍTICO** | Shim ou apply 025 |
| EV-19 | `revoke_expired_subscriptions` | **SECURITY DEFINER**; owner `postgres`; **EXECUTE** para `PUBLIC`; sem `auth.uid()`; muta `companies`, `company_licenses`, `users`, `user_subscriptions` | Cancelamento/bloqueio em massa | **CRÍTICO** | CRON-02 antes de REVOKE |
| EV-20 | `validate_master_code` | EXECUTE para `authenticated` no repo alvo; histórico **024.4**: também `anon` no Hosted | Enumeração de códigos master | ALTO | Confirmar H-039-01 grants atuais |
| EV-21 | `redeem_master_code` | SECURITY DEFINER; corpo **Hosted** legado 011 (não 023b owner-only até apply) | Aluno pode resgatar master se regra Hosted antiga | ALTO | Versão corpo H-039-01 |
| EV-22 | `get_active_licenses_count(uuid)` | **Não** é SECURITY DEFINER (`prosecdef = false`; plpgsql **INVOKER**) | Contagem respeita **RLS** de `company_licenses` para o papel do chamador; EXECUTE amplo **não** prova vazamento automático | MÉDIO | Grants EXECUTE (H-039-01); alinhar com `count_company_student_licenses` 022 |
| EV-23 | `protect_users_billing_columns` | **Presente** no Hosted; evidência indica **`username` não** no conjunto protegido; relato **`academias_id` fora** de `billing_changed` | Metadados e ponte legado editáveis no cliente | **ALTO** | G-TRG-01 corpo integral |
| EV-24 | Triggers em `users` | Trigger de billing (`protect_users_billing_columns`) presente; lista completa em H-039-08 | Proteção parcial de colunas | ALTO | Comparar com 022 |
| EV-25 | `insert_user_profile_after_signup` | **Presente** (setup legado); SECURITY DEFINER; GRANT `anon`/`authenticated` (L-repo 006); corpo **não** valida `p_user_id = auth.uid()` no SQL local | Criação de perfil arbitrário se EXECUTE + corpo fraco | **ALTO** | Corpo real no Hosted H-039-11 |
| EV-26 | `migrate_weight_history_from_local` / `migrate_chat_messages_from_local` | Presentes em scripts legado; SECURITY DEFINER **sem** checagem `auth.uid()` no repo | Injeção de histórico em `p_user_id` alheio se EXECUTE client | **ALTO** | ACL H-039-11 |
| EV-27 | `create_auth_user` | Definida em script manual repo; presença no Hosted **depende** de execução histórica de setup — incluir em varredura H-039-11 | Criação arbitrária de contas em setup | MÉDIO | `proname` existe? |
| EV-28 | `platform_admin_roles` | Evidência SEC-025 / 025: **não** listada nos sete achados iniciais; H-039-10 coleta dedicada | Super Admin 017 pode estar **ausente** | ALTO | H-039-10 resultado arquivado |
| EV-29 | `reset_daily_counters` / `reset_uso_mensal_alunos` | INVOKER; EXECUTE PUBLIC (SEC-06) | Reset depende de RLS do chamador; risco se cron como owner | ALTO | REVOKE PUBLIC |
| EV-30 | JOIN code RPC EXECUTE | Preview/redeem join **ausentes**; master/validate com EXECUTE client documentado em apêndices 024.x | Superfície legada ativa | ALTO | H-039-01 completo exportado |

---

## Síntese para Fase 040

1. **Confirmado Hosted crítico:** `invites` (EV-01/02), `user_subscriptions` grants (EV-11), `revoke_expired_subscriptions` (EV-19), policies `companies` por username (EV-05), `app_settings` (EV-10), consumo 003 vs app 025 (EV-17/18), ausência join code (EV-16).  
2. **Confirmado comportamento multi-tenant legado:** `idx_student_academy_one_active` (EV-12).  
3. **Confirmado matiz positivo parcial:** `company_licenses` com RLS e policies de proprietário, admin legado e titular (EV-07/08); `get_active_licenses_count` invoker (EV-22).  
4. **Pendente arquivo detalhado:** colar exports CSV/texto H-039-01…12 em `FASE_039_HOSTED_RESULTADOS.md` (opcional futuro) para auditoria linha a linha.  
5. **Fase 040.2:** consultas READ-ONLY adicionais em [FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql) e roteiro [FASE_040_2_FECHAMENTO_PENDENCIAS.md](./FASE_040_2_FECHAMENTO_PENDENCIAS.md) para EV-28, EV-04, G-TRG, CRON-02, RPC-PEND.

---

## Atualização de documentos

Os arquivos FASE_040_* foram revisados para **substituir** a afirmação “sem resultados 039.1” por referência a este reconciliador e às fontes SEC-025 / H-039.1-M.

**Nenhuma implementação. Aguardar autorização.**