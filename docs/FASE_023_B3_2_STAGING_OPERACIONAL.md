# FASE 023-B.3.2 — Preparação operacional para staging (cupons)

**Data:** 2025-11-24  
**Status:** Documentação operacional — **não autoriza implantação**.  
**Classificação:** **PREPARADA OPERACIONALMENTE PARA STAGING** (procedimentos e queries prontos; execução depende de aprovação humana e ambiente staging).

---

## 1. Compatibilidade migrations × frontend — procedimento anti-janela 020a

### Risco (auditoria 023-B.3.1)

Com **somente 020a** no banco e **frontend novo** ativo, `applyCouponToUser` / `validate_and_apply_coupon` continuam na versão **012 (legada)**: sem idempotência, sem `user_coupon_links`, possível **duplo consumo** de `current_uses` em reaplicação.

O frontend novo usa `preview_coupon_code` após 020a (OK) e `validate_and_apply_coupon` (comportamento legado até 020b).

### Política operacional (sem alterar código)

| Regra | Descrição |
|-------|-----------|
| **R1 — Proibida** | Publicar frontend novo em staging/produção com **apenas 020a** aplicada **e** fluxos de signup/login que chamam `applyCouponToUser`. |
| **R2 — Obrigatória** | **020a + 020b no mesmo ciclo de manutenção** no banco staging, **antes** de liberar frontend que aplica cupom. |
| **R3 — Alternativa** | Manter build **antigo** de frontend em staging até concluir smoke de 020b; só então trocar artefato. |
| **R4 — Gate humano** | Checklist assinado: “020b aplicada + smoke apply OK” **antes** do passo 8 (publicação FE staging). |

### Ciclo controlado recomendado (banco primeiro)

```
[Freeze comunicado] → Backup → Pré-cheques SQL
  → 020a → smoke preview (anon + JWT)
  → 020b → smoke apply / reapply / concorrência
  → [GO] publicar frontend staging
  → smoke E2E cadastro com cupom
  → 021 → smoke RLS + B2B/recargas
  → monitoramento 24–48h
```

### Smoke tests entre etapas (read-only / RPC via SQL Editor ou client com JWT)

| Após | Teste | Critério de sucesso | Falha → interromper |
|------|--------|---------------------|----------------------|
| 020a | `SELECT preview_coupon_code('CODIGO_TESTE');` | JSON com `valid` coerente | Rollback decisão; não aplicar 020b |
| 020a | `SELECT check_coupon_payment_access('CODIGO_TESTE');` | Sem campos internos; só success/plan_linked/message | Documentar quebra para consumidores externos |
| 020b | Apply autenticado (JWT real) | `success: true`, 1 vínculo em `user_coupon_links` | **Não publicar FE**; investigar |
| 020b | Reapply mesmo user/cupom | `already_applied: true` | **Não publicar FE** se ausente |
| 020b | Contador | `current_uses` += 1 só na 1ª vez | Parar se divergir |
| Pós-FE | Cadastro E2E staging | Plano atualizado + login | Rollback FE para build anterior |
| 021 | Privilégios tabela | `has_table_privilege('authenticated', 'coupons', 'SELECT') = false` | Não promover para prod |

### Procedimento de interrupção

| Ponto | Condição STOP | Ação imediata |
|-------|----------------|---------------|
| Pré-020a | Duplicatas em `user_coupon_links` | Não aplicar 020a; corrigir dados (com aprovação) |
| Pós-020a | Preview falha | Não aplicar 020b; restaurar funções ou backup |
| Pós-020b | Apply/smoke falha | **Não publicar frontend**; manter FE antigo se já publicado |
| Pós-021 | B2B/recarga quebrados | Avaliar restore backup; não avançar para prod |

---

## 2. Integridade `user_coupon_links` — consultas READ-ONLY

Executar no **SQL Editor do staging** (ou `psql` somente leitura). Nenhuma destas queries escreve dados.

### 2.1 Vínculos duplicados (bloqueiam 020a)

```sql
-- Duplicatas lógicas (se constraint ainda não existir)
SELECT user_id, coupon_id, COUNT(*) AS n
FROM public.user_coupon_links
GROUP BY user_id, coupon_id
HAVING COUNT(*) > 1;

-- Confirmar constraint
SELECT conname, contype
FROM pg_constraint
WHERE conrelid = 'public.user_coupon_links'::regclass
  AND conname = 'unique_user_coupon_link';
```

| Achado | Impacto | Resolução (somente após aprovação) |
|--------|---------|-------------------------------------|
| `n > 1` | **020a falha** ao criar UNIQUE | Deduplicar manualmente; manter 1 vínculo por par; auditar contadores |
| constraint ausente | Esperado pré-020a | 020a cria; falha se houver duplicatas |

### 2.2 Referências inválidas

```sql
-- user_id órfão
SELECT ucl.id, ucl.user_id
FROM public.user_coupon_links ucl
LEFT JOIN public.users u ON u.id = ucl.user_id
WHERE u.id IS NULL;

-- coupon_id órfão
SELECT ucl.id, ucl.coupon_id
FROM public.user_coupon_links ucl
LEFT JOIN public.coupons c ON c.id = ucl.coupon_id
WHERE c.id IS NULL;
```

| Achado | Impacto | Resolução |
|--------|---------|-----------|
| Órfãos | Integridade referencial quebrada ou CASCADE já removeu pai | Investigar origem; limpar vínculos inválidos com backup |

### 2.3 Divergência contador × vínculos (pós-020b relevante)

```sql
-- Por cupom: usos declarados vs vínculos existentes
SELECT
    c.id,
    c.code,
    c.current_uses,
    c.max_uses,
    COUNT(ucl.id) AS link_count,
    c.current_uses - COUNT(ucl.id) AS uses_minus_links
FROM public.coupons c
LEFT JOIN public.user_coupon_links ucl ON ucl.coupon_id = c.id
GROUP BY c.id, c.code, c.current_uses, c.max_uses
HAVING c.current_uses IS DISTINCT FROM COUNT(ucl.id);

-- Legado: apply 012 incrementava current_uses sem vínculo — esperado ANTES de 020b
SELECT c.code, c.current_uses, COUNT(ucl.id) AS links
FROM public.coupons c
LEFT JOIN public.user_coupon_links ucl ON ucl.coupon_id = c.id
GROUP BY c.id, c.code, c.current_uses
HAVING c.current_uses > 0 AND COUNT(ucl.id) = 0;
```

| Achado | Impacto | Resolução |
|--------|---------|-----------|
| `uses_minus_links != 0` após 020b | Contador inconsistente | Congelar cupom; reconciliar com auditoria; ajuste manual contador/vínculos |
| usos sem vínculos pré-020b | **Esperado** histórico | Baseline documentado; 020b passa a exigir vínculo em novos usos |

### 2.4 Contadores acima do limite

```sql
SELECT id, code, current_uses, max_uses, is_active
FROM public.coupons
WHERE current_uses > max_uses
   OR current_uses < 0;

SELECT id, code, current_uses, max_uses
FROM public.coupons
WHERE is_active = true
  AND current_uses >= max_uses;
```

| Achado | Impacto | Resolução |
|--------|---------|-----------|
| `current_uses > max_uses` | Dados corrompidos | Desativar cupom; corrigir contador |
| esgotados ainda ativos | Preview retorna inválido | Operacional OK; opcional desativar |

---

## 3. Consumidores externos / Cakto — `check_coupon_payment_access`

### 3.1 Inventário no repositório (pesquisa 023-B.3.2)

| Fonte | Referência | Classificação |
|-------|------------|---------------|
| TypeScript / TSX | **Nenhuma** `.rpc('check_coupon_payment_access')` | Inexistente no app |
| Edge Functions `supabase/functions/` | **Nenhuma** | Inexistente |
| Migrations ativas | `020a` (shim → preview), `021` (grants) | **Substitui** implementação legada no banco |
| Legado SQL | `supabase/migration_criar_sistema_cupons_cakto.sql` | Documentação histórica |
| Docs | `FASE_023_B3_*`, `MIGRATIONS_BILLING_ORDER.md` | Operacional |
| Testes | `couponArchitecture.test.ts` (presença na migration) | Estático |

### 3.2 Contrato legado vs 020a (campos removidos no shim)

| Campo / comportamento legado | App TS | Risco externo |
|------------------------------|--------|----------------|
| `coupon_id` | Não usa | Dashboards SQL, n8n, Retool |
| `cakto_customer_id` | Não usa | Validação pagamento Cakto |
| `linked_accounts_count`, `max_linked_accounts` | Não usa | Limite contas Cakto |
| `current_uses`, `max_uses` na resposta | Não usa | Painéis internos |
| Erros `CUPOM_INEXISTENTE`, `LIMITE_CONTAS_ATINGIDO`, etc. | UI mapeia tipos legados em `InviteCodeEntry`, mas RPC é **preview** | Integrações que parseiam `error` antigo |

### 3.3 Checklist obrigatório **antes da 020a** (decisão humana)

- [ ] Supabase Dashboard → **Logs / API**: filtrar `check_coupon_payment_access` (30–90 dias).
- [ ] Revisar **SQL salvos**, relatórios BI, automações **fora** do repo.
- [ ] Confirmar com operação Cakto se algum fluxo validava cupom via RPC (não só webhook).
- [ ] Listar integrações que liam `coupon_id` ou contadores na resposta.
- [ ] Se consumidor ativo precisa de semântica Cakto: **decisão** — adiar 020a, wrapper dedicado, ou migrar consumidor para `preview_coupon_code`.
- [ ] Registrar responsável e data da verificação no ticket de staging.

---

## 4. Auditoria assinaturas e privilégios — consultas READ-ONLY (staging)

> Resultados do PostgreSQL **local** (harness 023-B.3) **não** representam o Hosted. Repetir **no projeto staging** após cada migration.

### 4.1 Assinaturas e overloads (RPCs de cupom + billing)

```sql
SELECT
    n.nspname AS schema,
    p.proname AS name,
    pg_get_function_identity_arguments(p.oid) AS args,
    pg_get_function_result(p.oid) AS result_type,
    p.prosecdef AS security_definer,
    pg_get_userbyid(p.proowner) AS owner,
    array_to_string(p.proconfig, ', ') AS config
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'activate_b2b_code',
    'apply_paid_recharge',
    'apply_paid_recharge_service',
    'processar_recarga_paga',
    'redeem_master_code'
  )
ORDER BY p.proname, args;
```

### 4.2 EXECUTE por role

```sql
SELECT
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS args,
    acl.privilege_type,
    acl.grantee::regrole
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN LATERAL aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) acl
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'activate_b2b_code',
    'apply_paid_recharge',
    'apply_paid_recharge_service',
    'processar_recarga_paga',
    'redeem_master_code'
  )
ORDER BY p.proname, acl.grantee::text;
```

### 4.3 Tabelas cupons — RLS e privilégios

```sql
SELECT
    c.relname,
    c.relrowsecurity AS rls_enabled,
    c.relforcerowsecurity AS force_rls,
    pg_get_userbyid(c.relowner) AS table_owner
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links');

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN ('coupons', 'user_coupon_links')
ORDER BY table_name, grantee, privilege_type;
```

### 4.4 BYPASSRLS em roles relevantes

```sql
SELECT rolname, rolsuper, rolbypassrls, rolcanlogin
FROM pg_roles
WHERE rolname IN (
    'postgres', 'supabase_admin', 'authenticator',
    'anon', 'authenticated', 'service_role'
)
ORDER BY rolname;
```

### 4.5 Achado 021 — grants por **nome** apenas

Os blocos `DO $$ ... proname = 'activate_b2b_code'` na 021 podem não alcançar overloads. Na staging, comparar resultado de **4.1** com o esperado em `021_coupon_rls_and_privilege_hardening.sql`.

---

## 5. Reconciliação de planos — `plan_divergence`

### Comportamento (020b, READ-ONLY no código)

Na **reaplicação** (vínculo já existe, `ON CONFLICT DO NOTHING`):

- Retorno: `success: true`, `already_applied: true`, `plan`, `current_plan`, `plan_divergence` (boolean).
- **Não** executa `UPDATE` em `users.plan_type` / `subscription_status`.
- Contador **não** incrementa novamente.

### Identificação (staging)

```sql
SELECT
    u.id,
    u.username,
    u.plan_type,
    u.subscription_status,
    c.code AS coupon_code,
    c.plan_linked,
    u.plan_type IS DISTINCT FROM c.plan_linked AS plan_divergence
FROM public.user_coupon_links ucl
JOIN public.users u ON u.id = ucl.user_id
JOIN public.coupons c ON c.id = ucl.coupon_id
WHERE u.plan_type IS DISTINCT FROM c.plan_linked;
```

### Correção manual (somente após aprovação explícita)

1. Registrar ticket com `user_id`, cupom, plano atual vs esperado.
2. Confirmar legitimidade do cupom (preview + auditoria comercial).
3. Aplicar correção via fluxo **confiável** existente (RPC com GUC `coupon_apply` / suporte interno service_role) — **não** `UPDATE` direto pelo cliente.
4. **Não** automatizar em migration nem script sem revisão de billing.

O frontend (`LoginPage`) apenas **registra warning** em `plan_divergence`; não corrige.

---

## 6. Git e integridade local

| Comando | Resultado |
|---------|-----------|
| `C:\Program Files\Git\bin\git.exe` | Falha: `BUG (fork bomb)` |
| `C:\Program Files\Git\cmd\git.exe` | **Funcional** para status restrito |

### Inventário alternativo (paths cupons 023-B.3)

| Estado | Caminho |
|--------|---------|
| Modificado | `services/couponService.ts` |
| Novo (??) | `docs/FASE_023_B3_RELATORIO.md` |
| Novo (??) | `services/__tests__/couponArchitecture.test.ts` |
| Novo (??) | `supabase/migrations/020a_coupon_preview_additive.sql` |
| Novo (??) | `supabase/migrations/020b_coupon_apply_transactional_consolidation.sql` |
| Novo (??) | `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql` |
| Novo (??) | `supabase/tests/coupon_023b3_*.sql/.ps1`, `run_coupon_023b3_pg_tests.ps1` |
| Novo (??) | `docs/MIGRATIONS_BILLING_ORDER.md` (no escopo restrito do status) |

> O repositório tem **~103 entradas** modificadas/não rastreadas no working tree (muitas fora do escopo cupons). **Não** executar commit nesta fase.

**Recomendação operacional:** usar `git.cmd` para revisão; evitar `git.exe` do `bin` até correção do ambiente.

---

## 7. Plano definitivo de staging (sequência)

| # | Passo | Responsável típico | Ponto de parada (NO-GO) |
|---|-------|-------------------|-------------------------|
| 0 | Identificar **projeto Supabase exclusivo de staging** (ref, URL, não prod) | DevOps | Usar projeto errado |
| 1 | Backup (snapshot / PITR) + export schema | DBA | Sem backup |
| 2 | Inventário inicial: queries §2 + §4 | DBA | Duplicatas / contadores inválidos |
| 3 | Checklist consumidores `check_coupon_payment_access` §3.3 | Produto + Ops | Consumidor Cakto ativo não mapeado |
| 4 | Aplicar **020a** | DBA | Erro constraint / preview |
| 5 | Smoke preview + check shim (§1) | QA | Falha RPC |
| 6 | Aplicar **020b** | DBA | Erro apply |
| 7 | Testes apply, reapply, concorrência (repetir harness ou SQL Editor + 2 sessões) | QA | Idempotência/concorrência falha |
| 8 | **Publicar frontend staging** (build com `couponService`) | Release | **Somente após GO no passo 7** |
| 9 | Aplicar **021** | DBA | Privilege/RLS inesperado |
| 10 | Smoke com **JWT real** (anon preview, auth apply) | QA | 401/403 anômalo |
| 11 | Smoke **B2B** (`activate_b2b_code`) e **recargas** (`apply_paid_recharge` / webhooks) | QA | Regressão billing |
| 12 | Monitorar `current_uses` vs `link_count` (query §2.3) 24–48h | Ops | Drift |

### Justificação da ordem

1. **020a antes de 020b:** preview disponível; constraint prepara idempotência.  
2. **020b antes do FE:** elimina janela apply legado (R1/R2).  
3. **FE antes de 021:** validar cupons via RPC enquanto tabelas ainda acessíveis ao owner; se FE falhar, 021 ainda não bloqueou debug direto (opcional: alguns times aplicam 021 imediatamente após FE — manter **FE estável antes de 021** reduz risco em signup).  
4. **021 por último:** endurecimento irreversível de acesso cliente às tabelas; exige FE sem SELECT direto (confirmado no repo).

---

## 8. Matriz de riscos (resumo)

| ID | Risco | Prob. | Impacto | Mitigação operacional | Owner |
|----|-------|-------|---------|------------------------|-------|
| R-JANELA | FE novo + só 020a | Média se mal sequenciado | Alto (duplo uso) | R2: 020a+020b mesmo ciclo; gate passo 7→8 | Release |
| R-DUP | Duplicatas `user_coupon_links` | Baixa–Média | Bloqueia 020a | Query §2.1 pré-migration | DBA |
| R-CAKTO | Shim `check_coupon` | Média (externos) | Médio–Alto | Checklist §3.3 + logs API | Produto |
| R-OVR | Overloads RPC 021 | Média | Grants errados | Query §4.1–4.2 pós-021 | DBA |
| R-RLS | Owner BYPASSRLS sem FORCE | Conhecida | Médio | Auditoria §4.3–4.4 staging | Segurança |
| R-PLAN | `plan_divergence` | Baixa | Médio | Query §5 + correção manual | Suporte |
| R-GIT | CLI `bin\git.exe` | Local | Baixo | Usar `git.cmd`; inventário paths | Dev |

---

## 9. Pré-condições para iniciar staging

- [ ] Projeto staging identificado e isolado de produção.
- [ ] Backup validado e janela de manutenção aprovada.
- [ ] §2.1 sem duplicatas (ou plano de deduplicação aprovado).
- [ ] §3.3 concluído com responsável nomeado.
- [ ] Build frontend de staging disponível mas **não publicado** até passo 7.
- [ ] Equipe alinhada: **não** aplicar 021 em produção nesta rodada.
- [ ] Autorização explícita de negócio para descontinuar campos Cakto na RPC `check_coupon_payment_access`.

---

## 10. Recuperação (sem executar nesta fase)

| Falha após | Recuperação preferida | Parcial / irreversível |
|------------|----------------------|-------------------------|
| 020a | `DROP FUNCTION` preview + check; constraint pode permanecer | Baixo risco |
| 020b | Restaurar backup **ou** reverter para função 012 + recriar triggers legados (com reconciliação) | Vínculos `user_coupon_links` criados permanecem |
| FE publicado cedo | Reverter deploy FE para build anterior | Usuários podem ter cupom aplicado com comportamento misto |
| 021 | Restaurar backup pré-021 **ou** re-GRANT manual documentado | RLS habilitado permanece até revert |

---

## 11. Pendências — decisão humana

1. **Projeto Supabase staging:** URL/ref oficial do ambiente.  
2. **Consumidores externos** de `check_coupon_payment_access` (logs + operações).  
3. **Cupons Cakto** com `cakto_customer_id`: aceitar preview sem limite `linked_accounts`?  
4. **Política `plan_divergence`:** SLA e responsável por correção manual.  
5. **FORCE RLS** em `coupons` / `user_coupon_links`: necessário ou não no Hosted?  
6. **Commit/release:** quando corrigir `git.exe` e consolidar ~103 arquivos pendentes vs só pacote cupons.  
7. **Autorização formal** para executar migrations (esta fase **não** substitui go-live).

---

## 12. Classificação final

**PREPARADA OPERACIONALMENTE PARA STAGING**

Procedimentos, consultas READ-ONLY, matriz de riscos, sequência e critérios de parada estão documentados. A implantação continua **proibida** até aprovação humana explícita e conclusão dos checklists §3.3 e §9.

---

*Fase 023-B.3.2 — nenhuma migration aplicada, nenhum acesso Hosted, nenhum commit.*