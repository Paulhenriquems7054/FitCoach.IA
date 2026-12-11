# FASE 025 — Plano de correção de segurança e compatibilidade Hosted

**Tipo:** inspeção local + plano. Nenhuma correção foi implementada.  
**Data da inspeção:** 2026-11-30.  
**Fonte Hosted:** evidências fornecidas pelo responsável (SEC-01 a SEC-07 e ausência dos objetos de join code). Este relatório não consulta o Supabase Hosted.

**Regra de leitura:** arquivo de migration no repositório não prova aplicação no Hosted. Onde o corpo local diverge da evidência, o Hosted prevalece como estado conhecido e o arquivo local prevalece apenas como intenção ainda não comprovada.

---

## A. Resumo executivo

Os sete achados confirmados no Hosted correspondem a artefatos **legados** do repositório (`supabase/migration_*.sql`, `supabase/rls_policies.sql`, `supabase/schema.sql`, `supabase/migrations/003_novo_modelo_planos_academia.sql`). As migrations numeradas **010–025b** já descrevem boa parte da correção (RLS de assinatura sem escrita do cliente, trigger de billing, `platform_admin_roles`, consumo atômico, join code, convite de staff). A evidência Hosted mostra que esse pacote **não está aplicado** no que diz respeito a join code, `company_memberships`, `academy_consume_usage` e à função `verificar_limite_antes_uso` (no Hosted ela ainda é invoker, de três parâmetros, sem `auth.uid()`).

O risco imediato não é “falta de tabela de convite”. É privilégio demais em rotinas que **já existem** no Hosted:

1. `revoke_expired_subscriptions()` é `SECURITY DEFINER`, dona `postgres`, `EXECUTE` para `PUBLIC`, sem checagem de sessão, e altera empresas, licenças, usuários e assinaturas.
2. `user_subscriptions` tem RLS só de leitura do próprio `user_id`, sem policies de escrita, mas `anon` e `authenticated` têm `INSERT`, `UPDATE`, `DELETE` e `TRUNCATE`. `TRUNCATE` ignora RLS.
3. `invites` está sem RLS e com grants amplos. O app ainda cria, lê e aceita convite por essa tabela. Não há `CREATE TABLE invites` versionado.
4. A policy `Admins can manage companies` e o SELECT de `audit_logs` tratam `username` editável como privilégio. O trigger de billing citado na evidência não protege `username`. A tabela `platform_admin_roles` existe só na migration 017 local.
5. `app_settings` permite SELECT público e UPDATE de qualquer autenticado. Nenhum serviço TypeScript lê a tabela; isso não autoriza manter a policy.
6. `reset_daily_counters()` e `reset_uso_mensal_alunos()` são invoker com `EXECUTE` público. Não há chamador no frontend nem nas Edge Functions. O efeito em linhas alheias depende da RLS de quem chama; execução como dono da tabela (cron SQL) ignora essa limitação.
7. `verificar_limite_antes_uso` no Hosted segue o modelo da migration 003: recebe `p_user_id`, pode zerar contadores mensais e usa `academias_id`. O frontend atual envia também `p_company_id`. Consulta de limite não substitui débito transacional. O débito pretendido (`academy_consume_usage`) **não está no Hosted**.

Stripe, Cakto, assinatura B2C, recargas e cupons devem permanecer. Cupom não será removido nesta fase nem na primeira leva de correção. Convite individual de aluno deve deixar de ser caminho de adesão; a tabela `invites` deve continuar para staff e personal trainer depois de RLS, grant mínimo e papel explícito.

Nenhuma migration foi aplicada. Nenhum acesso ao Hosted foi feito. Nenhum commit ou push foi feito. O único arquivo criado é este relatório.

---

## B. Inventário dos achados Hosted

| ID | Objeto no Hosted (evidência) | Equivalente local que coincide | Equivalente local que NÃO coincide com o Hosted |
|---|---|---|---|
| SEC-01 | `revoke_expired_subscriptions()` DEFINER, owner `postgres`, EXECUTE `PUBLIC`, sem `auth.uid()` / `auth.role()`, sem parâmetros, escreve `companies`, `company_licenses`, `users`, `user_subscriptions` | `supabase/migration_revogar_acesso_automatico.sql` (cron comentado) | Nenhuma migration numerada revoga o EXECUTE nem adiciona guarda |
| SEC-02 | RLS on, não forçado; só policy SELECT do próprio `user_id`; sem policy INSERT/UPDATE/DELETE; grants DML+TRUNCATE para `anon`, `authenticated`, `service_role` | SELECT em `supabase/rls_policies.sql` e `010`; 010 **remove** policies de escrita | 010 **não** faz `REVOKE` de grants nem `FORCE ROW LEVEL SECURITY`. `rls_policies.sql` ainda **cria** INSERT/UPDATE do próprio usuário |
| SEC-03 | `invites` sem RLS; grants amplos; colunas e CHECKs `student`/`personal`, status `pending`/`accepted`/`expired`; FKs `academies` e `users`; `code` UNIQUE | Uso em `services/inviteService.ts`, `pages/ActivationSuccessPage.tsx`, `pages/StudentManagementPage.tsx`, `pages/LoginPage.tsx`; leitura em `025b` | **Não existe** `CREATE TABLE invites` no repositório. `025b` assume a tabela e `company_memberships` |
| SEC-04 | Policy `Admins can manage companies` com `dev123`, `Desenvolvedor`, `Administrador`; SELECT de `audit_logs` igual; `username` atualizável; trigger de billing não cobre `username` | `supabase/migration_criar_companies_licenses_SIMPLIFICADA.sql` (três nomes); `migration_criar_companies_licenses.sql` (dois nomes, sem Administrador); `supabase/migration_criar_tabela_audit_logs.sql` | 017 protege `username` e cria `platform_admin_roles`, mas **não reescreve** as policies de `companies` / `audit_logs` (comentário da própria 017: fica para fase posterior) |
| SEC-05 | `app_settings` RLS on; SELECT público; UPDATE para qualquer autenticado; grant de INSERT sem policy de INSERT; tabela vazia na consulta; PK `key` | `supabase/schema.sql` e `supabase/rls_policies.sql` | Nenhuma migration posterior restringe essa policy |
| SEC-06 | `reset_daily_counters()`, `reset_uso_mensal_alunos()` invoker, EXECUTE `PUBLIC` | `supabase/migration_add_plan_voice_chat_controls.sql`; `003_novo_modelo_planos_academia.sql` | 016 cria **outra** função, `reset_b2c_daily_counters_if_needed()`, só do próprio `auth.uid()`, e não revoga as duas funções legadas |
| SEC-07 | `verificar_limite_antes_uso` invoker, EXECUTE `PUBLIC`, `p_user_id` sem comparar com `auth.uid()`, lê `users`/`companies`, usa `academias_id`, pode zerar contadores | Corpo da função em `003` | 016 torna a função DEFINER com checagem de titular. 025 **remove** a assinatura de 3 argumentos e cria a de 4 (`p_company_id`), com licença de aluno. Evidência: Hosted ainda é a forma antiga; `academy_consume_usage` ausente |

Objetos que a evidência diz **não existirem** no Hosted (logo 022–025b não foram aplicados, ou não foram aplicados por completo):

`companies.join_code`, `join_code_version`, `join_code_revoked_at`, `company_memberships`, `join_code_attempts`, `join_code_events`, `company_monthly_usage`, `academy_consume_usage`, `preview_company_join_code`, `redeem_company_join_code`, `get_user_company_links`, `link_staff_company_membership`.

Não foi fornecida evidência sobre `platform_admin_roles`, `protect_users` pós-017, grants de `increment_voice_balance` / `processar_recarga_paga`, nem sobre `cron.job`. Esses pontos ficam na seção O.

---

## C. Arquivos locais envolvidos

### SQL que descreve o estado perigoso ainda compatível com o Hosted

- `supabase/migration_revogar_acesso_automatico.sql`
- `supabase/rls_policies.sql`
- `supabase/schema.sql` (`user_subscriptions`, `app_settings`)
- `supabase/migration_criar_companies_licenses.sql`
- `supabase/migration_criar_companies_licenses_SIMPLIFICADA.sql`
- `supabase/migration_criar_tabela_audit_logs.sql`
- `supabase/migration_add_plan_voice_chat_controls.sql`
- `supabase/migrations/003_novo_modelo_planos_academia.sql`
- `supabase/migration_rls_multi_tenant_completo.sql`
- `supabase/migration_corrigir_rls_recursao.sql`
- `supabase/migration_criar_tabela_invite_usages.sql`
- `supabase/migrations/009_criar_tabela_preconfigured_workouts.sql`
- Scripts manuais de cron: `supabase/FINALIZAR_CONFIGURACAO_CRON.sql`, `supabase/atualizar_cron_com_valores_reais.sql`, `supabase/migration_atualizar_cron_renovacao.sql`, `supabase/migration_criar_cron_renovacao_assinaturas.sql` (chamam a Edge `check-subscription-renewals`, não a RPC `revoke_expired_subscriptions`)
- Scripts que tratam username como papel: `supabase/FORCAR_DEV123_ILIMITADO.sql`, `supabase/MARCAR_COMO_DEV.sql`, `supabase/create_default_users*.sql`, `supabase/marcar_usuario_como_desenvolvedor.sql`

### SQL de correção já escrito e não comprovado no Hosted

- `supabase/migrations/010_billing_security_phase1.sql` até `025b_remediation_multiacademy_security.sql`
- Ordem pretendida: `docs/MIGRATIONS_BILLING_ORDER.md`
- Testes SQL locais: `supabase/tests/017_platform_authorization_checks.sql`, `supabase/tests/018_user_insert_privilege_checks.sql`

### Aplicação

- `services/inviteService.ts`
- `services/academiaLimitsService.ts`
- `services/consumptionCompanyContext.ts` (import dinâmico do serviço de limite)
- `services/userCompanyLinksService.ts`
- `services/joinCodeService.ts`
- `services/subscriptionService.ts`
- `services/subscriptionRenewalService.ts` (sem importadores encontrados)
- `services/renewalService.ts` (cliente desativado de propósito)
- `services/trialService.ts`, `services/cancellationService.ts`, `services/caktoService.ts`, `services/gymSubscriptionService.ts`, `services/personalTrainerService.ts`, `services/accountDeletionService.ts`, `services/companyService.ts`, `services/subscriptionValidationMiddleware.ts`, `services/supabaseService.ts`
- `services/couponService.ts`, `services/rechargeService.ts`, `services/recargaService.ts`, `services/b2bCodeService.ts`, `services/masterCodeService.ts`
- `services/platformAuthorizationService.ts`, `utils/developerUtils.ts`
- `pages/LoginPage.tsx`, `pages/StudentManagementPage.tsx`, `pages/ActivationSuccessPage.tsx`, `pages/ProfilePage.tsx`
- `supabase/functions/stripe-webhook/index.ts`
- `supabase/functions/cakto-webhook/index.ts`
- `supabase/functions/check-subscription-renewals/index.ts`

Não há `CREATE TABLE` de `invites` em nenhum `.sql` do repositório. A tabela do Hosted é anterior ao versionamento atual ou foi criada fora das migrations.

---

## D. Funções, serviços, componentes e páginas afetados

### SEC-01 — quem precisa executar `revoke_expired_subscriptions`

Busca em `*.sql`, `*.ts`, `*.tsx`, `*.js` e documentação:

| Consumidor | Encontrado |
|---|---|
| RPC no frontend (`supabase.rpc`) | Não |
| Edge Functions | Não. `check-subscription-renewals` atualiza `user_subscriptions` e `users` com service role e **não** chama esta RPC |
| Serviço administrativo TypeScript | Não |
| `cron.schedule` ativo no SQL | Apenas **comentado** em `migration_revogar_acesso_automatico.sql` (`0 2 * * *`) |
| Documentação | `docs/ANALISE_ARQUITETURAL_COMPLETA.md`, `docs/GUIA_IMPLEMENTACAO_PROXIMOS_PASSOS.md`, `docs/RESUMO_EXECUTIVO_CORRECOES.md` recomendam execução diária às 2h |
| Script de teste | `supabase/scripts/teste_fluxo_completo.sql` |

**Quem deve executar no desenho futuro:** um único job de backend com service role (Edge agendada ou `pg_cron` chamando SQL como `service_role` / função com guarda), não o browser e não `PUBLIC`.

O job já existente no desenho local é outro: `check-subscription-renewals` (meia-noite UTC, Bearer `RENEWAL_CHECK_TOKEN`, lock `renewal_job_lock`). Ele trata só assinaturas B2C com `current_period_end` no dia e **não** cancela `companies` nem `company_licenses`. Os dois fluxos não são substitutos um do outro. Remover a RPC antes de saber se algum cron Hosted a chama deixaria empresas vencidas ativas.

A função legada ainda decide bloqueio por `users.gym_id` único (`gym_id IS NULL` ou `gym_id` igual ao id da empresa cancelada). Isso não representa aluno em várias academias nem personal em mais de um tenant. Mesmo depois de restringir quem executa, o corpo precisa ser revisto antes de rodar em produção multi-vínculo.

### SEC-02 — acessos a `user_subscriptions`

| Origem | Operação | Papel necessário |
|---|---|---|
| `services/subscriptionService.ts` | SELECT; em seguida UPDATE `status = 'expired'` se `current_period_end` passou | SELECT do titular. O UPDATE do cliente deve ser removido do desenho; a evidência indica que já não há policy de UPDATE, e o `catch` engole a falha |
| `services/subscriptionValidationMiddleware.ts` | SELECT | Titular |
| `services/trialService.ts` | SELECT após RPC `start_user_trial` | Titular. A escrita do trial, na 010, é a RPC DEFINER |
| `services/cancellationService.ts` | SELECT; cancelamento via `request_subscription_cancel` | Titular lê; escrita só pela RPC |
| `services/caktoService.ts`, `services/companyService.ts`, `services/personalTrainerService.ts`, `services/gymSubscriptionService.ts`, `services/accountDeletionService.ts` | SELECT e, em alguns serviços, UPDATE | Leitura do titular ou do webhook. UPDATE direto do cliente não deve ser reaberto |
| `services/subscriptionRenewalService.ts` | SELECT e UPDATE de período/status | Código morto (nenhum import). Não reativar no cliente |
| `services/supabaseService.ts` | SELECT em `getActiveSubscription`; cancelamento via RPC | Titular |
| `supabase/functions/stripe-webhook/index.ts` | SELECT / INSERT / UPDATE com service role | `service_role` |
| `supabase/functions/cakto-webhook/index.ts` | SELECT / INSERT / UPDATE com service role | `service_role` |
| `supabase/functions/check-subscription-renewals/index.ts` | SELECT / UPDATE com service role, depois de `RENEWAL_CHECK_TOKEN` | `service_role` |
| RPCs locais 010/012 | `start_user_trial`, `request_subscription_cancel`, `set_cancel_at_period_end` escrevem a tabela como DEFINER | `authenticated` só na RPC, não na tabela |

Não há fluxo legítimo de `DELETE` ou `TRUNCATE` pelo usuário. `accountDeletionService` precisa ser conferido na implementação futura para apagar assinatura via service role ou RPC, não via grant de DELETE do `authenticated`.

### SEC-03 — `invites`

| Ação | Onde | Observação |
|---|---|---|
| Criação | `createInvite` em `inviteService.ts`; chamada em `StudentManagementPage.tsx` com papel `personal` | Código de 6 caracteres via `Math.random`, não CSPRNG. Insert direto na tabela |
| Consulta por código | `validateInvite` | `.eq('code', …).maybeSingle()` sem rate limit. Com RLS desligado e grant de SELECT, permite enumeração |
| Consulta por academia | `ActivationSuccessPage.tsx` | Busca convite `student` + `pending` da empresa e exibe o código. Também lê `companies.master_code` |
| Aceitação | `acceptInvite` em `LoginPage.tsx` | Aluno: a função **lança erro** e manda usar `#/academy-join`. Personal: chama `link_staff_company_membership` e, se a RPC passar, ainda faz UPDATE em `users` (`academy_id`, `tenant_role`, `academias_id`) e marca o convite `accepted` |
| Expiração | Só no cliente (`expires_at <= now`) e, se 025b existir, também na RPC | Não há job que grave `expired`. Status `expired` existe no CHECK e não é escrito pelo app |
| Revogação | Não há função de revogação | Status não tem `revoked`. 025b trata status diferente de `pending` como usado ou revogado, mas o CHECK do Hosted só admite `pending`, `accepted`, `expired` |
| Titularidade / papel | Criação não verifica se `created_by_user_id` é admin da academia. Aceite de personal depende da RPC 025b, ausente no Hosted | No Hosted, insert/update direto bastam para forjar convite |
| Repetição | `code` UNIQUE. Aceite não é transacional no TypeScript: UPDATE do usuário e UPDATE do convite são chamadas separadas | Dois aceites paralelos podem passar da validação `pending` |
| Concorrência | 025b usa `SELECT … FOR UPDATE` no convite | Só depois dessa migration |
| Associação indevida | Cliente escolhe `academy_id` no insert | Sem RLS, qualquer papel com INSERT associa o convite à academia que quiser |
| Auditoria | `invite_usages` via `logInviteUsage` | Tabela e RLS estão em `migration_criar_tabela_invite_usages.sql`, com policy por `users.gym_id`. Presença no Hosted não foi reconfirmada nesta fase |

`invited_role` no Hosted só aceita `student` e `personal`. O TypeScript também só tem esses dois. Papéis de funcionário (`instructor`, `receptionist`, `admin`) **não cabem** no CHECK atual. Preservar convite de funcionário exige ampliar o CHECK com migration, não reutilizar o valor `student`.

### SEC-04 — autorização por username

Policies:

- `Admins can manage companies` em `migration_criar_companies_licenses.sql` (`dev123`, `Desenvolvedor`) e na variante SIMPLIFICADA (inclui `Administrador`). A evidência Hosted inclui os três nomes, então o banco está mais perto da variante SIMPLIFICADA.
- `Admins can view audit logs` em `migration_criar_tabela_audit_logs.sql`: os três usernames **ou** `gym_role = 'admin'`.

Frontend que ainda trata nome como porta de demonstração, não como RLS:

- `pages/LoginPage.tsx`: atalho IndexedDB `dev` / `dev123` / `Desenvolvedor` com senha `dev123`.
- `pages/ProfilePage.tsx`: edição de credenciais dos usuários chamados Administrador e Desenvolvedor.
- `services/createDefaultUsers.ts`, `pages/CreateDefaultUsersPage.tsx`.

Caminho novo, local, ainda não comprovado no Hosted:

- `platform_admin_roles` e `current_user_has_platform_role` na 017.
- `utils/developerUtils.ts` e `services/platformAuthorizationService.ts` usam o cache da RPC, não o username.
- Não existe tabela `platform_admin_permissions`. O mecanismo equivalente é a própria `platform_admin_roles` (`platform_super_admin`, `platform_developer`).
- 017, 018, 019 e 022 impedem `UPDATE` direto de `username` e exigem `update_own_profile`. A evidência Hosted diz que o trigger atual **não** protege `username`. Logo a proteção da 017 não está no banco auditado.

`isGymAdmin()` em `developerUtils.ts` ainda lê `gym_role` devolvido pela RPC como cópia informativa. Isso é papel de academia, não prova de Super Admin. Não usar esse campo para autorização de plataforma.

### SEC-05 — `app_settings`

Definição local: PK `key`, coluna `value JSONB`, `updated_at`. Policies: SELECT `USING (true)`; UPDATE `USING (auth.role() = 'authenticated')`. Sem policy de INSERT, então o grant de INSERT não cria linha pela API enquanto a RLS estiver ligada para aquele papel.

Busca em `*.ts` / `*.tsx` / `*.js`: **nenhum** `.from('app_settings')`. A tabela vazia é compatível com ausência de uso no app atual. Classificação: não há chave para marcar como pública, administrativa, sensível, operacional ou de cobrança. Qualquer chave futura de cobrança ou segredo não pode nascer nessa policy.

### SEC-06 — resets

| Função | Chamador TS / Edge | Cron no repo | O que o corpo atualiza | EXECUTE público é necessário? |
|---|---|---|---|---|
| `reset_daily_counters()` | Não | Só comentário em `supabase/exemplos_uso.sql` e `PLAN_VOICE_CHAT_CONTROLS.md` | `users.voice_used_today_seconds`, `users.text_msg_count_today` de quem mudou o dia | Não |
| `reset_uso_mensal_alunos()` | Não. A 003 chama `PERFORM reset_uso_mensal_alunos()` dentro de um trigger comentado no final do arquivo | Não | `uso_texto`, `uso_imagem`, `uso_voz_minutos`, `periodo_uso_mes` de todos os usuários cujo mês mudou | Não |
| `reset_b2c_daily_counters_if_needed()` (016, não citada na evidência) | `services/usageLimitService.ts` | Não | Só a linha do `auth.uid()`, com `FOR UPDATE` | Deve ser `authenticated`, nunca `PUBLIC` |

Como as duas funções da evidência são invoker, um `authenticated` comum só altera linhas que a policy de UPDATE de `users` deixar. Isso **não** equivale a reset global pela API, salvo se a policy de UPDATE for ampla (`Admins can update gym students` em `rls_policies.sql` usa `gym_id` / `gym_role`) ou se o chamador for dono da tabela / `BYPASSRLS` (cron no SQL Editor). Por isso o plano revoga `PUBLIC` e tira a função do caminho de API, em vez de tratar o grant como se já fosse um reset irrestrito comprovado.

### SEC-07 — `verificar_limite_antes_uso`

Chamadores:

- `services/academiaLimitsService.ts` → `supabase.rpc('verificar_limite_antes_uso', { p_user_id, p_tipo_uso, p_quantidade, p_company_id })`.
- Dentro de `academy_consume_usage` nas migrations 016, 025 e 025b (função ausente no Hosted).

O serviço **aceita `userId` vindo da UI** e o repassa. Há checagem `auth.getUser().id === userId` apenas em `consumirUso`, não em `verificarLimiteAntesUso`. No Hosted (corpo estilo 003, invoker):

- Ler ou zerar outro usuário só ocorre se a RLS de `users` permitir SELECT/UPDATE daquela linha ao chamador.
- `p_quantidade` não é validado (valor negativo faz a soma passar do limite).
- O reset mensal é um UPDATE no meio de uma função de consulta. Não há `FOR UPDATE`. Duas sessões podem ver o mesmo saldo e ambas “poder usar”.
- `academias_id` é um único ponteiro. Aluno em duas academias consultaria só a empresa desse campo, não o vínculo ativo.
- A função devolve limite, uso, saldo e disponibilidade. Isso é dado de consumo. Não debita.

O débito pretendido no código novo é `academy_consume_usage` (lock, quantidade `>= 1`, licença na empresa). Enquanto essa RPC não existir no Hosted, o frontend que já a chama falha fechado (`success: false`). Não reabrir consumo por UPDATE direto em `users`.

---

## E. Matriz de privilégios e políticas

Estado **alvo** depois da correção. Não é o estado do Hosted hoje.

### `user_subscriptions`

| Papel | SELECT | INSERT | UPDATE | DELETE | TRUNCATE |
|---|---|---|---|---|---|
| `anon` | não | não | não | não | não |
| `authenticated` | só `user_id = auth.uid()`, policy existente | não | não | não | não |
| `service_role` | sim (webhooks e job) | sim | sim | sim, só processo de exclusão de conta | não |
| Dono da tabela | sem bypass casual | — | — | — | não para papéis de API |

RLS permanece habilitada. `FORCE ROW LEVEL SECURITY` só depois de confirmar que as funções DEFINER que escrevem a tabela são `postgres`/`BYPASSRLS` (webhooks usam service role, que no Supabase ignora RLS). Forçar RLS sem esse teste pode fazer o webhook passar a não gravar.

Não recriar as policies `"Users can create own subscriptions"` e `"Users can update own subscriptions"` de `rls_policies.sql`.

### `revoke_expired_subscriptions` e resets globais

| Função | EXECUTE |
|---|---|
| `anon`, `authenticated`, `PUBLIC` | não |
| `service_role` | sim, e a função recusa outro papel com `auth.role()` |
| Job | um agendamento identificável, com log em `audit_logs` (ator = job, contagens, sem PII) e `WHERE` já idempotente (`status = 'active'` / `access_blocked = false`) |

### `app_settings`

| Classe de chave | Leitura | Escrita |
|---|---|---|
| Pública (nenhuma identificada) | `authenticated` ou `anon` só se a chave estiver numa view/lista explícita | ninguém no cliente |
| Administrativa, operacional, cobrança, segurança | só RPC de platform admin ou service role | service role ou RPC com `platform_super_admin` |
| Tabela vazia | sem policy `USING (true)` | sem policy de UPDATE para `authenticated` |

Enquanto não houver chave, a policy segura é: RLS on, sem policy para `anon`/`authenticated`, grant só para `service_role`.

### `invites` (preservar a tabela)

| Papel | Operação |
|---|---|
| `anon` | nenhum grant de tabela |
| Aluno `authenticated` | nenhum SELECT por código na tabela. Adesão só por RPC de join code, quando existir |
| Admin da academia | INSERT de convite `personal` (e, numa migration posterior, papéis de staff) só para `academy_id` em que o vínculo administrativo esteja provado; não escolhe academia livremente |
| Convidado autenticado | nenhuma leitura da tabela. Aceite só por RPC que trava a linha, confere academia, papel, expiração e status `pending`, e marca `accepted` uma vez |
| `service_role` | manutenção e webhook, se necessário |

`TRUNCATE` revogado de `anon` e `authenticated`.

### Plataforma

Privilegio administrativo global: linha ativa em `platform_admin_roles` para `auth.uid()`, escrita só `service_role`, sem policy de UPDATE para o próprio usuário. Username, nome e e-mail não entram na policy. `gym_role = 'admin'` continua podendo ver log **da própria academia** depois que o critério deixar de ser `gym_id` solto e passar a ser vínculo (`company_memberships` ou licença), não log global.

### Funções de limite

| Função | Quem executa | Efeito |
|---|---|---|
| `verificar_limite_antes_uso` | `authenticated`, `p_user_id = auth.uid()`, `p_quantidade >= 1` | só leitura estável, ou reset mensal **apenas da própria linha** |
| `academy_consume_usage` | `authenticated` | único débito, com lock e empresa explícita |
| `reset_daily_counters`, `reset_uso_mensal_alunos` | ninguém na API | descontinuar a chamada; o reset por usuário fica dentro da RPC de consumo |

---

## F. Dependências Stripe, Cakto e B2C

Preservar estes caminhos. A correção de grant não pode tirar `service_role` dos webhooks.

| Fluxo | Onde grava | Colunas / tabelas |
|---|---|---|
| Stripe | `supabase/functions/stripe-webhook/index.ts` | `user_subscriptions` (insert/update de status), `users.plan_type`, `users.subscription_status` |
| Cakto B2C | `supabase/functions/cakto-webhook/index.ts` | `user_subscriptions`, `users`, `recharges`; também caminho B2B de `companies` / `issue_b2b_code` / `generate_master_code` e, no código local novo, `generate_company_join_code` |
| Renovação | `check-subscription-renewals` | `user_subscriptions.status`, `users.plan_type`, `users.subscription_status`. Exige `RENEWAL_CHECK_TOKEN`. Não chama `revoke_expired_subscriptions` |
| Trial | `start_user_trial` (010) + leitura em `trialService.ts` | `user_subscriptions` |
| Cancelamento | `request_subscription_cancel`, `set_cancel_at_period_end` | `user_subscriptions` |
| Recarga | `apply_paid_recharge` (authenticated, 011), `apply_paid_recharge_service` (service role), `processar_recarga_paga` (012 restringe a service role; 003 era aberta), `increment_voice_balance` (012 só service role) | `recharges` / `recargas`, `saldo_voz_extra`, `voice_balance_upsell` |
| Cliente de recarga | `services/rechargeService.ts`, `services/recargaService.ts` | RPC, não UPDATE de saldo |
| B2B legado | `activate_b2b_code`, `redeem_master_code`, `preview_b2b_code` | `users.gym_id`, `academy_id`, `gym_role`, `tenant_role`, `is_gym_managed` nas 011 e 023b |
| Cupom | `preview_coupon_code`, `validate_and_apply_coupon` em `services/couponService.ts` e `supabaseService.ts` | `users.plan_type` e vínculos de cupom. 021 revoga acesso direto a `coupons` e `user_coupon_links` **no arquivo local** |

`revoke_expired_subscriptions` também escreve `subscription_status`, `access_blocked` e `user_subscriptions.status`. Se o job e os webhooks rodarem juntos, os dois podem marcar a mesma assinatura. O `WHERE status = 'active'` torna a segunda escrita inócua, mas o bloqueio por `gym_id` pode atingir aluno B2B que a renovação B2C não deveria mexer. O job futuro precisa separar expiração B2C de cancelamento de empresa.

Cupom permanece. Antes de qualquer descontinuação futura, inventariar no Hosted (só leitura, fase posterior): usuários com uso em `coupons` / `user_coupon_links`, `plan_type` originado de cupom, chamadas em `couponService.ts`, `supabaseService.ts`, testes `services/__tests__/couponArchitecture.test.ts`, webhooks que não aplicam cupom diretamente, e relatórios que leiam `plan_linked`. Não apagar tabela, coluna, RPC nem histórico nesta fase.

---

## G. Dependências do modelo de tenant

Nenhum dos campos abaixo foi adotado como fonte única. Cada uso local relevante:

| Objeto | Campo | Operação | Regra atual no arquivo | Impacto no multi-vínculo | Recomendação |
|---|---|---|---|---|---|
| `revoke_expired_subscriptions` | `users.gym_id` | UPDATE de bloqueio | Um `gym_id` nulo ou igual à empresa cancelada | Aluno de duas academias seria bloqueado pela empresa cancelada do campo único; staff da mesma coluna também | Não usar esta função como está. Expirar licença/vaga do vínculo, não a pessoa inteira, salvo B2C sem vínculo |
| Policy `Companies can view own data` | `gym_role`, `gym_id` | SELECT `companies` | Admin cujo `gym_id` texto = `companies.id` | Segunda academia invisível | Trocar por membership `owner`/`admin` quando `company_memberships` existir. Até lá, não alargar a policy |
| Policy `Admins can manage companies` | `username` | ALL em `companies` | Lista de nomes | Não é tenant; é backdoor de plataforma | Substituir por `platform_admin_roles` depois da tabela existir e dos admins reais estarem semeados |
| Policy licenças | `gym_role`, `gym_id` | SELECT `company_licenses` | Admin com o mesmo `gym_id` | Staff/aluno de outra unidade não vê; admin “primário” vê a empresa errada se o campo estiver desatualizado | Dono `owner_id` permanece; admin por membership |
| `audit_logs` SELECT | `username`, `gym_role` | SELECT | Nomes globais ou qualquer `gym_role = admin` | Admin de uma academia pode ver log de outra, porque a policy não filtra `audit_logs.gym_id` | Platform admin via tabela de papéis; admin de academia só com `audit_logs.gym_id` no seu vínculo |
| `rls_policies.sql` e `migration_corrigir_rls_recursao.sql` em `users` | `gym_role`, `gym_id` | SELECT/UPDATE | Admin/trainer vê ou edita quem tem o mesmo `gym_id` | Personal independente e aluno multi-academia ficam de fora ou vazam entre si se compartilharem o campo | Não reaplicar este arquivo no Hosted. Novas policies por vínculo |
| `migration_rls_multi_tenant_completo.sql` | `gym_id` nas tabelas de peso, wellness, treino concluído, refeição, análise, receita, chat | SELECT | Admin/trainer com mesmo `gym_id` da linha | Histórico não segue o personal nem a segunda academia. Nutrição entra no mesmo pacote embora seja recurso opcional | Não promover este script. Dado de treino: dono da linha e profissional com vínculo explícito. Dado de nutrição: só o próprio aluno, salvo consentimento futuro |
| `009` `preconfigured_workouts` | `gym_id`, `gym_role` | SELECT | Trainer/admin da academia da linha | Mesmo problema de campo único | Manter dono por `user_id`. Academia só com vínculo |
| `invite_usages` | `gym_id` = `academy_id` | SELECT | Admin da academia | Quebra com dois vínculos | Adiar uso até a policy usar membership |
| `student_academy_links` (013/014) | `student_user_id` | SELECT próprio | Não usa `gym_id` como autorização | É vínculo aluno–academia legado, paralelo a `company_licenses` | Não apagar. Não é a fonte nova (`company_memberships`). Mapear duplicidade antes de unificar |
| `academy_subscriptions` (013) | vínculo do aluno | SELECT | Policy do aluno ligado | Modelo antigo de código de ativação | 024 local depreca a RPC 013. Hosted pode ainda ter a RPC antiga. Não remover tabela |
| `invites.academy_id` | FK para `academies` | INSERT/SELECT sem RLS | Academia livre no cliente | Convite pode apontar para academia alheia | RPC com checagem do criador |
| 011 `redeem_master_code` / `activate_b2b_code` | grava `gym_id`, `academy_id`, `gym_role`, `tenant_role`, `is_gym_managed` | UPDATE `users` | Um campo “academia atual” | Personal em duas academias perde o desenho multi-vínculo | Manter até o join code estar no Hosted. 023b local já impede aluno de resgatar master code; arquivo não comprovado no Hosted |
| 016 `verificar_limite` | `academias_id` | SELECT + UPDATE de contador | Uma empresa | Cota da academia errada | Shim com `auth.uid()` enquanto 025 não entra; depois cota em `company_monthly_usage` |
| 017 `get_platform_authorization_context` | lê `gym_role`, `tenant_role`, `gym_id`, `academy_id` | retorno JSON | Cópia informativa; autorização de plataforma é `platform_admin_roles` | UI pode tratar a cópia como permissão | Cliente só decide plataforma pelo booleano da RPC. Tenant futuro: `get_user_company_links` |
| 022/023 `redeem_company_join_code` | ainda **espelha** `academias_id`, `gym_id`, `academy_id`, `tenant_role` | UPDATE | Primeiro vínculo vira “primário” | Campo único continua existindo como espelho | Espelho não autoriza. Autorização = `company_licenses` (aluno, consome vaga) e `company_memberships` (staff, `consumes_seat = false`) |
| 025 contexto | devolve os quatro campos | leitura | Informativo | Mesmo risco de UI | Não usar na policy RLS |

`is_gym_managed` aparece no trigger de proteção (010/016/017/019/022) para o cliente não se promover, e em 011/023b para marcar o resgate. Não é lista de vínculos.

Treinos, sessões concluídas e evolução no script multi-tenant usam `gym_id` da linha comparado ao `gym_id` do profissional. Isso não distingue “personal da academia A” de “personal contratado também na academia B”, nem impede que o mesmo `gym_id` desatualizado abra o histórico. Recomendação: não aplicar `migration_rls_multi_tenant_completo.sql`; desenhar policy por membership quando o modelo novo estiver no Hosted. Até lá, o mínimo é não ampliar essas policies.

Nutrição (`meal_plans`, `meal_analyses`, `recipes`, chat alimentar) fica no próprio `user_id`. Não faz parte da autorização de academia.

---

## H. Divergências entre local e Hosted

| Tema | Local (arquivo) | Hosted (evidência) |
|---|---|---|
| `verificar_limite_antes_uso` | 016 DEFINER com `auth.uid()`; 025 assinatura de 4 argumentos e sem `academias_id` | Invoker, 3 argumentos, sem `auth.uid()`, usa `academias_id`, zera mês |
| Consumo | `academy_consume_usage`, `consume_b2c_*` | `academy_consume_usage` ausente. `consume_b2c_*` não foi confirmada |
| Join code e memberships | 022, 022b, 023, 023b, 024, 025, 025b | Objetos ausentes |
| Policies de escrita em `user_subscriptions` | `rls_policies.sql` cria; 010 remove | Só SELECT. Compatível com 010 **ou** com o SELECT antigo sem as policies de escrita terem sido criadas. Grants largos não foram revogados em nenhum dos dois arquivos |
| `FORCE RLS` | 021 comenta que **não** habilita FORCE | RLS de `user_subscriptions` não forçada. Combina com o arquivo |
| `invites` | Sem `CREATE TABLE`; app e 025b dependem dela | Tabela existe, RLS off |
| Username | 017 bloqueia UPDATE direto | Trigger de billing não protege `username` |
| `platform_admin_roles` | 017 | Sem evidência nesta coleta |
| Cron da revogação | Comentado | Não coletado. Pode existir no painel mesmo com o SQL comentado |
| Frontend de limite | Já envia `p_company_id` | Função de 3 argumentos: PostgREST tende a rejeitar argumento desconhecido. Efeito no app: verificação falha fechada (`podeUsar: false`), não liberação |
| Aceite de personal | Exige RPC 025b | RPC ausente: `acceptInvite` falha fechado para personal. Insert de convite continua possível se o grant existir |
| Adesão de aluno no app | `acceptInvite` recusa `student` e aponta join code | Join code ausente no banco. O único código compartilhado ainda compatível com o Hosted, no código legado, é master/ativação (`redeem_master_code`, `redeem_academy_activation_code`), que as migrations 023b/024 locais querem restringir ou deprecar |

Aplicar 025 sozinha no Hosted atual falha: ela apaga a função de 3 argumentos, grava em `company_monthly_usage` e chama `user_has_active_student_license` / `company_memberships`. Aplicar 025b sozinha falha pelo mesmo motivo e ainda exige `invites`.

---

## I. Riscos de regressão

1. **Lockout de Super Admin.** Trocar a policy de `companies` para `platform_admin_roles` antes de criar a tabela e de inserir os usuários reais remove o único admin que o Hosted reconhece hoje (os usernames).
2. **Webhook Stripe/Cakto.** `REVOKE` em `user_subscriptions` tem de poupar `service_role`. `FORCE RLS` sem teste de webhook pode impedir a gravação mesmo com grant.
3. **Expiração B2C.** O cliente em `subscriptionService.ts` tenta UPDATE ao detectar período vencido. Se a policy já não existe, isso já falha em silêncio. Mover a expiração só para o job é correto, desde que o job esteja implantado e o token configurado. Sem job, assinatura vencida some da UI e continua `active` no banco até o webhook.
4. **Empresas vencidas.** Revogar EXECUTE de `revoke_expired_subscriptions` sem agendar substituto deixa academia expirada ativa. O corpo atual, se continuar rodando como está, bloqueia por `gym_id` e pode derrubar aluno multi-academia ou personal.
5. **Limite de IA.** Substituir a função de 3 argumentos pela de 4 sem o restante da 025 quebra o RPC. Manter a de 3 argumentos sem checagem de titular mantém o achado SEC-07. O shim da seção J é o meio-termo.
6. **Convite de aluno na tela de sucesso.** `ActivationSuccessPage` mostra convite `student`. RLS que esconda essa linha muda a tela. O código mestre também é lido no cliente (`master_code`); endurecer `companies` sem ajustar a página esconde o código de adesão legado antes do join code existir.
7. **Staff.** CHECK só `student`/`personal`. Ampliar papéis sem RPC permite insert aberto dos novos papéis. Apertar RLS sem RPC de aceite impede o personal de entrar.
8. **Cupom e master code.** Não dropar `validate_and_apply_coupon`, `redeem_master_code` nem `activate_b2b_code` na mesma leva do privilégio. 023b/024 mudam regra de negócio (aluno não usa master code) e dependem de join code que o Hosted não tem.
9. **Reset público.** Revogar as funções de reset não muda o comportamento do app, porque ninguém as chama. Se algum cron manual as usa, o reset diário/mensal deixa de ser global até entrar na RPC por usuário (016).
10. **Nutrição e treino.** Reaplicar `migration_rls_multi_tenant_completo.sql` abre histórico entre pessoas com o mesmo `gym_id`. Não faz parte da correção P0.
11. **Scripts `MARCAR_*DEV*.sql` e login `dev123`.** Continuam no repo. Não executá-los no Hosted. O atalho da `LoginPage` é IndexedDB, não policy, mas contradiz a regra de não usar username como privilégio.

---

## J. Correções recomendadas, por prioridade

Nenhuma delas deve ser escrita como migration nesta fase. A ordem de implementação está na seção K.

### P0-1 — `revoke_expired_subscriptions`

- **Problema:** qualquer cliente PostgREST pode executar uma função DEFINER que cancela empresas, expira licenças, bloqueia usuários e expira assinaturas.
- **Evidência:** SEC-01; corpo em `supabase/migration_revogar_acesso_automatico.sql` linhas 13–103, `SECURITY DEFINER`, sem `auth.uid()`; cron apenas comentado.
- **Alteração recomendada:** `REVOKE ALL` de `PUBLIC`, `anon` e `authenticated`. `GRANT EXECUTE` só para `service_role`. No corpo, sair imediatamente se `auth.role()` não for `service_role`. Registrar em `audit_logs` contagens e horário, sem lista de e-mails. Manter os `WHERE` idempotentes. Não dropar a função. Não agendar de novo até revisar o critério `gym_id` (seção G). Origem do job: Edge já autenticada por segredo, ou `pg_cron` que não use o papel `authenticated`.
- **Risco de regressão:** empresas deixam de ser canceladas se hoje existir cron no Hosted e o REVOKE ocorrer antes de recriar o job. Bloqueio por `gym_id` continua errado para multi-vínculo se o corpo não mudar.
- **Dependências:** evidência de `cron.job` (seção O). Webhooks não chamam esta função.
- **Teste:** cenário 20; cenário 12 e 13 em staging.
- **Migration:** sim, futura, só de privilégio e guarda. Não incluir ainda a reescrita multi-vínculo no mesmo passo, para o diff permanecer revisável. A reescrita é P1, antes de religar o cron.
- **Ação manual:** conferir no painel se o job `revoke-expired-subscriptions` existe; não colar a service role em SQL de cron (os scripts `FINALIZAR_CONFIGURACAO_CRON.sql` embutem placeholder de chave — não usar esse padrão).

### P0-2 — Grants de `user_subscriptions`

- **Problema:** `TRUNCATE` e DML concedidos a `anon` e `authenticated`. RLS não cobre `TRUNCATE`. Não há policy de escrita, então INSERT/UPDATE/DELETE via API já tendem a falhar; o grant continua à espera de policy frouxa ou de sessão SQL.
- **Evidência:** SEC-02. Local: policy SELECT em `rls_policies.sql` e 010; 010 remove policies de escrita e não revoga grants. Nenhum `REVOKE` sobre `user_subscriptions` nas migrations.
- **Alteração recomendada:** `REVOKE INSERT, UPDATE, DELETE, TRUNCATE` de `PUBLIC`, `anon` e `authenticated`. Manter `SELECT` para `authenticated`. Manter DML de `service_role` sem `TRUNCATE`. Não criar policy de escrita para o usuário. Ajustar `subscriptionService.ts` para não tentar UPDATE (só na fase de implementação). Expiração fica no job/webhook.
- **Risco:** se algum fluxo cliente ainda grava assinatura por engano e “funciona” por uma policy que a evidência não viu, ele passa a falhar. A evidência diz que essa policy não existe. Stripe/Cakto usam service role e seguem.
- **Dependências:** mapa da seção D. `accountDeletionService` se fizer DELETE com o usuário logado.
- **Teste:** cenários 1, 2, 11, 18, 19.
- **Migration:** sim, futura. `FORCE ROW LEVEL SECURITY` em passo separado, depois de um pagamento de teste em staging.
- **Ação manual:** confirmar owner da tabela e se `service_role` possui `BYPASSRLS` antes do FORCE.

### P0-3 — `invites` sem abrir mão da tabela

- **Problema:** RLS desligada e grants amplos permitem ler e gravar convite de qualquer academia, enumerar `code` e aceitar vínculo.
- **Evidência:** SEC-03. App: `inviteService.ts`, `StudentManagementPage.tsx`, `LoginPage.tsx`, `ActivationSuccessPage.tsx`. Sem `CREATE TABLE` versionado.
- **Alteração recomendada:** não `DROP TABLE`. Habilitar RLS. Revogar todos os privilégios de `anon` e `authenticated`, inclusive `TRUNCATE`. Não criar policy de SELECT por código. Criação e aceite passam a RPC DEFINER no passo em que `company_memberships` existir (025b já esboça o aceite com `FOR UPDATE`). Até lá, um endurecimento mínimo no Hosted: RLS on + sem policy para a API, e a página de sucesso deixa de depender de listar convite `student`. Convite `student` novo: proibido na RPC. Linhas `student` já gravadas: permanecem para histórico; aceite de aluno continua recusado no `acceptInvite`. Personal: só depois da RPC, para não recolocar UPDATE direto com a RLS desligada. Ampliar CHECK para funcionário numa migration própria, com os papéis `instructor`, `admin`, `receptionist` se o produto os usar, `consumes_seat = false`.
- **Risco:** `createInvite` e a tela de sucesso quebram até a RPC e a UI de join code. Isso é preferível ao grant aberto, e deve ser combinado com a comunicação de que adesão de aluno usa código da empresa — código que **ainda não está no Hosted**.
- **Dependências:** decisão de qual código o aluno usa no intervalo (master/ativação legado versus esperar 022). Não dá para desligar o convite de aluno e o master code no mesmo dia se o join code não existir.
- **Teste:** cenários 4, 5, 7, 16, 17.
- **Migration:** sim. Primeiro um baseline `CREATE TABLE IF NOT EXISTS` alinhado às colunas já confirmadas, só se for preciso versionar; no Hosted a tabela já existe, então a migration de correção deve ser só RLS/grants/RPC, idempotente.
- **Ação manual:** não apagar linhas. Coleta read-only de contagem por `invited_role` e `status` (seção O) antes de fechar a UI.

### P0-4 — `app_settings`

- **Problema:** qualquer pessoa lê; qualquer autenticado atualiza.
- **Evidência:** SEC-05; `rls_policies.sql` linhas 188–197; zero leituras no app.
- **Alteração recomendada:** remover as duas policies. `REVOKE ALL` de `anon` e `authenticated`. `GRANT` só `service_role`. Sem chave pública identificada, não criar view pública.
- **Risco:** baixo no app atual. Se o painel ou um script externo grava configuração por essa tabela, a escrita passa a exigir service role.
- **Dependências:** nenhuma de cobrança encontrada.
- **Teste:** cenário 1 e 2 contra `app_settings`.
- **Migration:** sim, futura, independente das demais.
- **Ação manual:** repetir a listagem de linhas em staging no momento do apply; a consulta anterior veio vazia e pode ter mudado.

### P0-5 — resets com EXECUTE público

- **Problema:** API pode chamar reset em massa no que a RLS de UPDATE permitir; cron como dono da tabela reseta todo mundo.
- **Evidência:** SEC-06; funções em `migration_add_plan_voice_chat_controls.sql` e `003`. Nenhum chamador TS/Edge.
- **Alteração recomendada:** `REVOKE ALL` de `PUBLIC`, `anon` e `authenticated`. Não dar grant a `authenticated`. Não dropar ainda. Reset diário B2C fica em `reset_b2c_daily_counters_if_needed` quando a 016 for aplicada (só a própria linha). Reset mensal de academia fica dentro de `academy_consume_usage` (025b), não numa função global.
- **Risco:** cron manual não documentado para de ter efeito global.
- **Dependências:** evidência de `cron.job` e de `pg_proc.proacl` dessas funções.
- **Teste:** cenário 2 (chamada rejeitada) e cenário 11 (contador B2C não zera o do vizinho).
- **Migration:** sim, só privilégio.
- **Ação manual:** se um cron Hosted chamar essas funções, apontá-lo para o job service role depois da 016, não devolver `PUBLIC`.

### P0-6 — `verificar_limite_antes_uso` compatível com o Hosted atual

- **Problema:** a função viva no Hosted aceita `p_user_id` arbitrário, não valida quantidade e pode zerar contadores. A 025 corrige isso, mas exige tabelas que o Hosted não tem. O frontend já manda `p_company_id`.
- **Evidência:** SEC-07; corpo 003 versus 016 versus 025; chamada em `academiaLimitsService.ts`.
- **Alteração recomendada:** um shim anterior à 025, na assinatura que o Hosted tem hoje (`uuid, text, integer`), DEFINER, `search_path` fixo: recusar se `auth.uid()` for nulo ou diferente de `p_user_id`; recusar `p_quantidade` nula ou `< 1`; não aceitar papel service_role vindo do browser. Reset mensal só depois desse filtro, só na própria linha. Manter leitura por `academias_id` **até** a 025, e documentar que o resultado é da empresa desse campo, não de todos os vínculos. `REVOKE` de `PUBLIC` e de `anon`; `GRANT` a `authenticated`. Não tratar o retorno como consumo. O consumo continua a esperar `academy_consume_usage`. No `academiaLimitsService`, a checagem de `auth.uid() === userId` deve existir também na consulta (defesa no cliente, não substitui a função).
- **Risco:** chamadas com `p_company_id` continuam incompatíveis com a assinatura de 3 argumentos até a 025. O serviço já falha fechado. Quem consultava o limite de outro `user_id` (admin) deixa de conseguir; o admin não deve usar esta RPC para isso.
- **Dependências:** não depende de join code. Não aplicar o `DROP FUNCTION` da 025 neste passo.
- **Teste:** cenários 2, 3, 4, 20.
- **Migration:** sim, shim. A 025, mais tarde, substitui o corpo e remove a assinatura antiga num único apply já com `company_monthly_usage` criado.
- **Ação manual:** gravar `pg_get_functiondef` antes e depois em staging. Não executar a função contra usuários reais para “ver o que acontece”; ela escreve contador.

### P1-1 — Super Admin sem username

- **Problema:** policy administrativa e de auditoria confiam em `username`, e o usuário pode alterar o próprio username.
- **Evidência:** SEC-04; SQLs citados na seção D; 017 ainda não reescreve as policies e não está comprovada no Hosted.
- **Alteração recomendada:** aplicar a fundação 017 (tabela, RLS sem policy para `authenticated`, trigger de `username`, RPC `get_platform_authorization_context`) **e** semear via service role os `auth.users.id` reais de Super Admin e desenvolvedor de plataforma. Só então recriar `Admins can manage companies` e o SELECT global de `audit_logs` com `current_user_has_platform_role('platform_super_admin')`. Admin de academia deixa de ver todos os logs. Não criar `platform_admin_permissions` sem necessidade: dois papéis na 017 cobrem o desenho atual. Auditoria: INSERT em `audit_logs` pelo service role / função DEFINER nas ações de grant, revogação de papel, cancelamento de empresa e rotação de código. O cliente não recebe INSERT em `audit_logs`.
- **Risco:** lockout se a policy mudar antes do seed. Login `dev123` local não cria linha em `platform_admin_roles`.
- **Dependências:** lista dos UUIDs que hoje operam como desenvolvedor (ação manual, sem usar o username como prova permanente).
- **Teste:** cenários 9 e 10.
- **Migration:** 017 já existe; a troca das policies é migration nova (a 017 declara que não mexe nessas policies).
- **Ação manual:** seed SQL no painel, com service role, dos UUIDs aprovados. Não rodar `FORCAR_DEV123_ILIMITADO.sql`.

### P1-2 — Adesão por código compartilhado (já especificada em 022–025b)

- **Problema:** o app novo chama RPCs que o Hosted não tem. O Hosted ainda tem convite aberto e, no legado, master code / ativação.
- **Evidência:** seção 5 do pedido; `docs/MIGRATIONS_BILLING_ORDER.md`; funções em `022_join_code_shared_adhesion.sql`.
- **Alteração recomendada:** implantar a cadeia já escrita, em staging, sem editar a regra nesta fase de plano:
  - `companies.join_code`, `join_code_version`, `join_code_rotated_at`, `join_code_revoked_at`;
  - `company_memberships` com `consumes_seat` falso para staff e personal;
  - `join_code_attempts` e `join_code_events` sem grant para a API;
  - `preview_company_join_code`: rate limit (30 / 15 min no arquivo), resposta que não distingue “não existe” de “revogado” além do necessário para a UX já definida no serviço;
  - `redeem_company_join_code`: `FOR UPDATE` na empresa, rate limit mais baixo (10 / 15 min), recusa se `join_code_revoked_at` não for nulo, recusa sem vaga (`max_licenses`), idempotência se o aluno já tem licença ativa, uma vaga por aluno ativo;
  - `get_user_company_links` para a UI multi-vínculo;
  - `link_staff_company_membership` somente na forma 025b (código de convite obrigatório, papel diferente de aluno, `consumes_seat = false`);
  - `get_owner_join_code` / `rotate_company_join_code` só dono/admin daquela empresa;
  - `SELECT` de `companies.join_code` revogado do cliente (022 já faz `REVOKE SELECT (join_code)`).
- **Risco:** 023 ainda copia o primeiro vínculo para `gym_id` / `academias_id`. Enquanto alguma policy antiga usar esses campos, o espelho muda autorização. Por isso P0 de RLS de `invites` e a não reaplicação das policies por `gym_id` vêm antes, e a troca das policies de academia para membership vem **junto** do apply de 022/023, não meses depois.
- **Dependências:** `companies`, `company_licenses`, `get_active_licenses_count`, `pgcrypto`. Cakto que chama `generate_company_join_code` precisa da função (service role na 022).
- **Teste:** cenários 3 a 9, 14, 15, 16, 17.
- **Migration:** as 022, 022b, 023, 023b, 024, 025, 025b já existem. Não criar outras até esse pacote falhar num ensaio em staging.
- **Ação manual:** gerar join code para empresas ativas que hoje só têm `master_code`, via função service role, e guardar o valor no canal que o dono já usa. Não logar o código em `audit_logs.details` em claro se o log for legível por admin amplo.

### P1-3 — Corpo da revogação de empresa, depois do modelo de vínculo

- **Problema:** mesmo com EXECUTE restrito, a função bloqueia pessoas pelo `gym_id`.
- **Alteração recomendada:** cancelar `companies` vencidas; expirar licenças daquela empresa; revogar memberships daquela empresa; não setar `access_blocked` em quem tiver outro vínculo ativo ou assinatura B2C ativa. B2C sem empresa continua pelo `user_subscriptions.current_period_end`.
- **Risco:** aluno de academia cancelada permaneceria com acesso se a query de “outro vínculo” estiver errada.
- **Dependências:** P1-2 aplicado.
- **Teste:** cenários 4, 5, 12, 13.
- **Migration:** nova, depois de 022–025b.
- **Ação manual:** religar o cron só nessa versão.

### P2 — Cupom, master code, policies antigas de treino

- Inventário read-only de cupom antes de descontinuar.
- 023b (master code só owner/admin) só quando o aluno já tiver join code no mesmo deploy.
- Não aplicar `rls_policies.sql` nem `migration_rls_multi_tenant_completo.sql` por cima do Hosted.
- Remover, na fase de implementação de código, o UPDATE cliente em `subscriptionService.ts` e o arquivo morto `subscriptionRenewalService.ts`, ou deixá-lo explicitamente inerte como `renewalService.ts`.

---

## K. Sequência de migrations futuras

Não criar esses arquivos agora. Ordem sugerida para um staging copiado do Hosted, nunca direto em produção:

| Passo | Conteúdo | Depende de | Pode ir sem join code? |
|---|---|---|---|
| 0 | Backup e coleta da seção O | — | sim |
| 1 | P0-1 guarda e REVOKE de `revoke_expired_subscriptions` | saber se há cron | sim |
| 2 | P0-2 REVOKE DML/TRUNCATE em `user_subscriptions` | — | sim |
| 3 | P0-4 `app_settings` | — | sim |
| 4 | P0-5 REVOKE dos dois resets | — | sim |
| 5 | P0-6 shim de `verificar_limite_antes_uso` (3 argumentos) | — | sim |
| 6 | P0-3 RLS/grants de `invites` sem RPC de aluno | combinado com o canal de adesão que continuar válido | sim, com regressão de UI |
| 7 | 017 + seed manual de `platform_admin_roles` | UUIDs reais | sim |
| 8 | Troca das policies de username | passo 7 aplicado e testado | sim |
| 9 | 010 e 011 só nas partes ainda ausentes (RPCs de billing, trigger), sem reabrir policy de escrita | pré-requisitos de `docs/MIGRATIONS_BILLING_ORDER.md` | sim |
| 10 | 012, 016 (consumo B2C e academia no modelo `academias_id`), 018, 019, 020a, 020b, 021 | 9 | sim |
| 11 | 022, 022b, 023, 023b | `companies` e licenças | não |
| 12 | Baseline idempotente de `invites` se a 025b exigir colunas que o Hosted não tenha; depois 024, 025, 025b | 11 e tabela `invites` | não |
| 13 | Policies de academia/licença/auditoria por `company_memberships`, no lugar de `gym_id` | 11 | não |
| 14 | Reescrita de `revoke_expired_subscriptions` e religação do cron | 13 | não |
| 15 | `FORCE RLS` em `user_subscriptions` se o ensaio de webhook passar | 2 | sim |

Conflitos conhecidos se a ordem for ignorada:

- 025 dá `DROP FUNCTION verificar_limite_antes_uso(uuid, text, integer)` e quebra o shim e qualquer cliente antigo.
- 025b dá `DROP FUNCTION link_staff_company_membership(uuid, text)` e cria a de três argumentos. O `inviteService` já chama a de três argumentos.
- 010 e `rls_policies.sql` discordam sobre INSERT/UPDATE de assinatura. Não executar `rls_policies.sql` depois da 010.
- 024 faz as RPCs 013 devolverem `deprecated_use_join_code`. Sem a 022, o aluno fica sem adesão.
- 017 não altera a policy de username; a policy nova tem de ser outro arquivo, depois do seed.

---

## L. Testes necessários

Executar em **staging** com cópia restaurada, ou em transação que sofra `ROLLBACK`. Não executar no Hosted de produção. Não usar dados reais de aluno em teste destrutivo; usar usuários sintéticos.

Papéis de referência: anônimo; autenticado sem vínculo; aluno de uma academia; aluno de duas; aluno de academia e de personal; personal independente; personal associado a academia; professor; admin de academia; Super Admin; B2C; assinatura B2C vencida; empresa cancelada; empresa com uma vaga; dois alunos na última vaga.

| # | Pré-condição | Ação | Resultado esperado | Falha | Ambiente |
|---|---|---|---|---|---|
| 1 | Papel `anon` | `SELECT/INSERT/UPDATE/DELETE` em `user_subscriptions`; chamar `revoke_expired_subscriptions`, resets e `verificar_limite` | tudo negado | alguma linha volta ou alguma função executa | staging |
| 2 | Autenticado comum | o mesmo, mais UPDATE do próprio `app_settings` e SELECT de `invites` por código alheio | SELECT da própria assinatura permitido; resto negado. Limite só com o próprio uid | altera assinatura, lê configuração, lê convite, zera contador alheio | staging |
| 3 | Aluno com uma licença ativa | consultar limite da própria empresa e consumir 1 texto pela RPC de consumo, quando ela existir | uma unidade debitada; segunda leitura vê o novo uso | débito em outra empresa ou só “pode usar” sem débito atômico | staging |
| 4 | Aluno em duas academias | consultar e consumir informando cada empresa | cotas independentes; bloqueio de uma não zera a outra | uso cai na empresa do `academias_id` fixo | staging após 025 |
| 5 | Aluno em academia e com personal | abrir treino e nutrição | nutrição só do próprio usuário; treino visível ao profissional com vínculo daquela empresa | personal vê refeição, ou vê treino da outra academia | staging após policies novas |
| 6 | Personal sem academia | aderir com join code de aluno | recusado como consumo de vaga de aluno; pode existir tenant próprio sem `consumes_seat` de academia | ganha licença de aluno | staging após 022 |
| 7 | Personal com convite `personal` pending | aceitar uma vez e repetir | uma membership staff, `consumes_seat = false`, convite `accepted`; segunda tentativa falha | duas vagas de aluno, ou aceite sem convite | staging após 025b |
| 8 | Professor / staff | mesmo fluxo com papel de staff, quando o CHECK permitir | não consome vaga | `company_licenses` de aluno criada | staging |
| 9 | Admin da academia A | criar convite para a academia B; ler `audit_logs` da B; atualizar `companies` da B | negado | escreve B ou lê log global | staging após P0-3 e P1-1 |
| 10 | Super Admin semeado em `platform_admin_roles` | gerir empresa; em seguida trocar o próprio username para `dev123` com a conta de outro usuário | Super Admin real segue autorizado; o outro usuário não vira admin | policy volta a aceitar username | staging |
| 11 | B2C com assinatura ativa | webhook de teste não se aplica; chamar reset global e consumo B2C | só o próprio contador diário muda, via RPC 016 | zera `text_msg_count_today` de outro usuário | staging após 016 |
| 12 | B2C com `current_period_end` no passado | rodar o job de renovação/expiração autorizado | status `expired` uma vez; segunda execução não altera de novo | cliente autenticado consegue dar UPDATE | staging |
| 13 | Empresa com `expires_at` no passado e aluno também ligado a outra empresa ativa | job de revogação já reescrito | empresa e licenças da vencida canceladas; aluno segue na outra | `access_blocked` na pessoa inteira | staging após P1-3 |
| 14 | Empresa com `max_licenses` preenchido | adesão de aluno extra | erro de vaga; licença não criada | licença acima do teto | staging após 022 |
| 15 | Uma vaga restante, dois alunos | dois `redeem` simultâneos | uma licença; a outra falha | duas licenças | staging, teste de concorrência |
| 16 | Join code com `join_code_revoked_at` preenchido, ou convite `accepted` | reutilizar | recusa estável, sem nova membership | vínculo criado | staging |
| 17 | Usuário autenticado | muitas tentativas de código inválido acima do limite do arquivo (preview 30/15 min, redeem 10/15 min) | `rate_limited`; sem lista de códigos válidos | cada tentativa revela se o código existe | staging |
| 18 | Evento Stripe já gravado em `stripe_webhook_events` | reenviar o mesmo evento | segunda gravação não duplica assinatura nem soma saldo | segundo período ou segundo crédito | staging |
| 19 | `cakto_transaction_id` já único | reenviar webhook | idempotente, como o índice e `register_and_apply_cakto_recharge` | segunda recarga | staging |
| 20 | Autenticado comum e anônimo | `REVOKE` já aplicado; chamar `revoke_expired_subscriptions` e `verificar_limite` com uid de terceiro | permissão negada; nenhuma empresa cancelada; contador do terceiro intacto | função executa | staging |

O cenário 15 não deve ser improvisado em produção.

---

## M. Critérios de aceite

1. `anon` e `authenticated` não executam `revoke_expired_subscriptions`, `reset_daily_counters` nem `reset_uso_mensal_alunos`.
2. A função de revogação, se chamada como `service_role`, não altera linhas já canceladas/expiradas na segunda execução e grava contagem em `audit_logs`.
3. `anon` e `authenticated` não possuem `INSERT`, `UPDATE`, `DELETE` nem `TRUNCATE` em `user_subscriptions`. O titular ainda lê a própria linha. Um evento Stripe e um evento Cakto de teste gravam pelo webhook.
4. `invites` permanece. `anon` não seleciona por `code`. Convite `student` novo não é o caminho de adesão. Personal/staff não incrementa vaga de aluno.
5. Nenhuma policy de `companies` ou `audit_logs` referencia `dev123`, `Desenvolvedor` ou `Administrador`. Super Admin de teste, com linha em `platform_admin_roles`, ainda administra. Um usuário que altere o username para esses nomes não administra.
6. `authenticated` não atualiza `app_settings`.
7. `verificar_limite_antes_uso` recusa uid diferente do autenticado e quantidade `< 1`. O débito de uso, quando a RPC de consumo existir, é uma operação separada e concorrente-segura.
8. Join code, quando implantado, recusa código revogado, estoura rate limit, não passa da última vaga com duas sessões, e não coloca staff em vaga de aluno.
9. Cupons, `redeem_master_code`, `activate_b2b_code`, webhooks e tabelas financeiras continuam presentes até a fase própria de descontinuação.
10. `npm test` das suítes em `services/__tests__/` ligadas a billing, cupom, join code e platform authorization passa no repositório da fase de implementação. `npm run build` passa. Isso não substitui o ensaio SQL em staging.

---

## N. Plano de rollback

1. Restaurar o backup lógico tomado no passo 0 da seção K. Esse é o rollback de verdade para `REVOKE`, policy e função DEFINER.
2. Se o backup não for desejável para um passo só de grant: script inverso, guardado fora do apply, que devolve `GRANT EXECUTE` e as policies antigas **somente** das funções/tabelas daquele passo. Não versionar de volta o grant `PUBLIC` em `revoke_expired_subscriptions` como estado desejado; é só emergência.
3. Não usar `DROP FUNCTION` das RPCs de billing como rollback: Stripe/Cakto e o app passam a receber erro de função inexistente.
4. Join code: rollback é restaurar backup. `DROP COLUMN join_code` com adesões já feitas perde o código e órfãos em `company_memberships`.
5. Seed de `platform_admin_roles`: rollback é `status = 'revoked'` nas linhas do teste, não `DROP TABLE`, se a policy nova já apontar para a tabela — dropar a tabela com a policy dependente trava todos os admins.
6. Frontend: reverter o deploy da UI que chama RPC de 4 argumentos se o banco tiver voltado à função de 3 argumentos.
7. Nenhum rollback apaga `user_subscriptions`, `payments`, `recharges`, `coupons` ou `cakto_webhooks`.

---

## O. Itens que dependem de nova evidência Hosted

Coleta futura somente leitura, no pacote já esboçado em `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql` e `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql`. Não faz parte desta fase.

| Lacuna | Por que muda o plano |
|---|---|
| `cron.job` com `revoke_expired_subscriptions`, `reset_daily_counters` ou `reset_uso_mensal_alunos` | Define se o REVOKE precisa de job substituto no mesmo apply |
| `pg_get_functiondef` de `verificar_limite_antes_uso` e `proacl` | Confirma se o corpo é exatamente o da 003 ou um meio-termo |
| Owner de `user_subscriptions` e `relrowsecurity` / `relforcerowsecurity` | Decide se `FORCE RLS` é seguro |
| Grants atuais de `increment_voice_balance` e `processar_recarga_paga` | 003 concede efeito aberto; 012 restringe. Não se sabe qual está no Hosted |
| Existência de `platform_admin_roles`, `protect_users_billing_columns` e se o corpo menciona `username` | A evidência diz que username não é protegido. Falta saber se a 010/012 está parcial |
| Contagem de `invites` por `invited_role` e `status`, sem exportar `code` | Diz se há convite de aluno em uso e se a tela de sucesso tem o que mostrar |
| Presença de `invite_usages`, `academy_subscriptions`, RPCs 013, `redeem_master_code` | Define o intervalo em que o aluno ainda entra por código legado |
| Linhas em `app_settings` no momento do apply | A consulta citada veio vazia |
| UUIDs que devem receber `platform_super_admin` | Sem isso o passo 8 causa lockout |
| Histórico `schema_migrations` no Hosted | Continua desconhecido. Não inferir pela pasta local |
| Se PostgREST está com `db-extra-search-path` e mais de uma sobrecarga da função de limite | Evita o apply da 025 escolher a função errada |

---

## Correções — ficha única

### SEC-01

- Problema: RPC DEFINER de cancelamento executável por `PUBLIC`.
- Evidência: dono `postgres`, sem checagem de sessão, escreve quatro tabelas.
- Objeto: `public.revoke_expired_subscriptions()`; arquivo `supabase/migration_revogar_acesso_automatico.sql`.
- Alteração: REVOKE + guarda `service_role` + log. Não remover.
- Risco: cron Hosted desconhecido; corpo usa `gym_id`.
- Dependências: webhooks não a chamam; job `check-subscription-renewals` é outro fluxo.
- Teste: 12, 13, 20.
- Migration: sim, futura.
- Ação manual: inspecionar `cron.job` antes.

### SEC-02

- Problema: DML e TRUNCATE para papéis de API, RLS sem escrita e sem FORCE.
- Evidência: grants citados; só policy de SELECT do `user_id`.
- Objeto: `public.user_subscriptions`; policies em `rls_policies.sql` e `010`.
- Alteração: revogar DML/TRUNCATE de `anon` e `authenticated`; manter SELECT e service role.
- Risco: expiração feita pelo browser deixa de ser tentada (já deve falhar).
- Dependências: Stripe, Cakto, trial, cancelamento por RPC, job de renovação.
- Teste: 1, 2, 11, 18, 19.
- Migration: sim.
- Ação manual: ensaio de webhook antes de `FORCE RLS`.

### SEC-03

- Problema: convites sem RLS.
- Evidência: colunas, CHECKs, FKs e grants do Hosted.
- Objeto: `public.invites`; `services/inviteService.ts`; páginas de login, gestão de aluno e sucesso de ativação. Sem migration de criação.
- Alteração: RLS e grants mínimos; aluno fora do aceite; staff/personal via RPC; tabela conservada.
- Risco: UI de código de aluno e CREATE direto quebram de propósito.
- Dependências: canal substituto de adesão (join code ainda ausente no Hosted).
- Teste: 4, 5, 7, 16, 17.
- Migration: sim, sem DROP.
- Ação manual: contagem por papel/status, sem exportar códigos.

### SEC-04

- Problema: admin por username editável.
- Evidência: policy de `companies` e de `audit_logs`; trigger de billing não inclui `username`.
- Objeto: policies nos SQLs de companies e audit_logs; 017 ainda não ligada a essas policies.
- Alteração: `platform_admin_roles` + seed + policy nova. Não usar e-mail nem nome.
- Risco: lockout.
- Dependências: UUIDs reais; 017 aplicada antes da troca da policy.
- Teste: 9 e 10.
- Migration: 017 existente + migration nova das policies.
- Ação manual: seed com service role.

### SEC-05

- Problema: configuração legível por todos e gravável por qualquer login.
- Evidência: policies do `rls_policies.sql`; tabela vazia na coleta; nenhum uso no TypeScript.
- Objeto: `public.app_settings`.
- Alteração: sem policy para a API; grant service role.
- Risco: baixo no app; desconhecido para script externo.
- Dependências: nenhuma de cobrança no repo.
- Teste: 1 e 2.
- Migration: sim.
- Ação manual: reler as linhas no apply.

### SEC-06

- Problema: reset global invocável pela API, efeito em massa limitado pela RLS do chamador e ilimitado se o chamador for o dono.
- Evidência: funções invoker com EXECUTE `PUBLIC`; sem chamador no app.
- Objeto: `reset_daily_counters`, `reset_uso_mensal_alunos`.
- Alteração: REVOKE. Substituto por usuário só na 016/025b.
- Risco: cron manual para de funcionar.
- Dependências: nenhuma chamada de aplicação.
- Teste: 2 e 11.
- Migration: sim.
- Ação manual: procurar as funções em `cron.job`.

### SEC-07

- Problema: consulta de limite que escreve contador e confia em `p_user_id` e `academias_id`.
- Evidência: função invoker no Hosted; 016 e 025 só no repo; frontend envia o user id.
- Objeto: `public.verificar_limite_antes_uso`; `services/academiaLimitsService.ts`.
- Alteração: shim com titularidade e quantidade; consumo fica na RPC transacional quando ela for implantada.
- Risco: assinatura de 4 argumentos do app não encontra função no Hosted e falha fechada.
- Dependências: não usar 025 antes de `company_monthly_usage`.
- Teste: 2, 3, 4, 20.
- Migration: shim primeiro; 025 depois.
- Ação manual: guardar a definição atual da função antes do replace.

---

## Fechamento operacional

- O repositório foi alterado **somente** pela criação deste arquivo: `docs/audits/FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md`.
- Nenhuma migration foi aplicada.
- Nenhum acesso ao Supabase Hosted foi feito.
- Nenhum SQL foi executado no banco.
- Nenhum commit e nenhum push foram feitos.
- Nenhuma correção de código ou de policy foi implementada.

### Sequência recomendada de correção

1. Coleta read-only da seção O em staging/Hosted, por quem opera o banco.  
2. Privilegio P0 (revogação DEFINER, grants de assinatura, `app_settings`, resets, shim de limite, RLS de `invites`) sem join code.  
3. Fundação de Super Admin (017 + seed) e só então troca das policies de username.  
4. Billing 010–021 ainda ausente, preservando Stripe, Cakto, cupom e B2C.  
5. Pacote 022–025b de código compartilhado, vaga de aluno e convite de staff.  
6. Policies de tenant por vínculo, no lugar de `gym_id` / `username`.  
7. Reescrita do job de expiração e, por último, descontinuação planejada de cupom e de convite de aluno — com inventário, não nesta fase.

### Pontos não confirmados

- Se as migrations 010–021 estão parciais no Hosted (a policy de SELECT sem escrita é compatível com a 010; os grants não são).
- Corpo exato das funções de limite e de recarga no Hosted.
- Existência de cron.
- Existência de `platform_admin_roles`.
- Volume e papel das linhas de `invites`.
- Qual código o aluno usa hoje em produção (convite, master code ou ativação 013).
- Owner e `BYPASSRLS` que tornariam `FORCE RLS` seguro.
- Conteúdo futuro de `app_settings` (vazio na evidência, sem consumidor no app).

### Arquivos inspecionados

Migrations numeradas: `supabase/migrations/001_create_billing_system.sql`, `002_fix_plans_table_structure.sql`, `003_novo_modelo_planos_academia.sql`, `004_adicionar_planos_manuais_sem_ia.sql`, `005_adicionar_campo_teste_sem_ia.sql`, `006_corrigir_rls_insert_users.sql`, `007_criar_trigger_perfil_automatico.sql`, `008_trigger_perfil_simples.sql`, `009_criar_tabela_preconfigured_workouts.sql`, `009b_b2b_codes_baseline.sql`, `010_billing_security_phase1.sql`, `011_phase1_gap_closure.sql`, `012_audit_remediation.sql`, `012b_academy_tables_baseline.sql`, `013_academy_activation_security.sql`, `014_academy_activation_code_protection.sql`, `015_academy_links_select_privilege_hardening.sql`, `016_usage_consumption_security.sql`, `017_platform_authorization_foundation.sql`, `018_user_insert_privilege_hardening.sql`, `019_insert_trusted_kinds_restriction.sql`, `020a_coupon_preview_additive.sql`, `020b_coupon_apply_transactional_consolidation.sql`, `021_coupon_rls_and_privilege_hardening.sql`, `022_join_code_shared_adhesion.sql`, `022b_join_code_privilege_hardening.sql`, `023_join_code_seat_role.sql`, `023b_redeem_master_owner_only.sql`, `024_deprecate_rpc_013_student_adhesion.sql`, `025_multi_tenant_usage_and_platform_links.sql`, `025b_remediation_multiacademy_security.sql`.

SQL solto e policies: `supabase/migration_revogar_acesso_automatico.sql`, `supabase/rls_policies.sql`, `supabase/schema.sql`, `supabase/migration_criar_companies_licenses.sql`, `supabase/migration_criar_companies_licenses_SIMPLIFICADA.sql`, `supabase/migration_criar_tabela_audit_logs.sql`, `supabase/migration_add_plan_voice_chat_controls.sql`, `supabase/migration_rls_multi_tenant_completo.sql`, `supabase/migration_criar_tabela_invite_usages.sql`, `supabase/migration_corrigir_rls_recursao.sql`, `supabase/FINALIZAR_CONFIGURACAO_CRON.sql`, `supabase/migration_criar_funcao_increment_voice_balance.sql`, `supabase/scripts/teste_fluxo_completo.sql`, `supabase/tests/017_platform_authorization_checks.sql`.

Aplicação e Edge: `services/inviteService.ts`, `services/academiaLimitsService.ts`, `services/subscriptionService.ts`, `services/subscriptionRenewalService.ts`, `services/renewalService.ts`, `services/platformAuthorizationService.ts`, `utils/developerUtils.ts`, `services/couponService.ts`, `services/joinCodeService.ts`, `services/userCompanyLinksService.ts`, `pages/LoginPage.tsx`, `pages/StudentManagementPage.tsx`, `pages/ActivationSuccessPage.tsx`, `pages/ProfilePage.tsx`, `supabase/functions/stripe-webhook/index.ts`, `supabase/functions/cakto-webhook/index.ts`, `supabase/functions/check-subscription-renewals/index.ts`.

Documentação de ordem e auditoria anterior: `docs/MIGRATIONS_BILLING_ORDER.md`, `docs/FASE_021A_PLATFORM_AUTHORIZATION.md`, `AGENTS.md`, `docs/audits/FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md`, `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql`, `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql`.

Busca global adicional em `*.sql`, `*.ts` e `*.tsx` pelos símbolos: `revoke_expired_subscriptions`, `user_subscriptions`, `invites`, `app_settings`, `reset_daily_counters`, `reset_uso_mensal_alunos`, `verificar_limite_antes_uso`, `dev123`, `platform_admin_roles`, `join_code`, `gym_id`, `gym_role`, `academias_id`, `tenant_role`, `is_gym_managed`, `academy_id`.
