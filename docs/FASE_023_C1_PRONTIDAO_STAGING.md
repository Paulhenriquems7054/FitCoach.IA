# FASE 023-C.1 — Prontidão para staging (cupons)

**Data:** 2025-11-24  
**Modo:** READ-ONLY (sem Hosted, sem SQL de escrita, sem migrations, sem commit).  
**Não autoriza implantação.**

---

## 1. Resumo executivo

| Dimensão | Situação |
|----------|----------|
| Pacote SQL local (020a / 020b / 021) | **Íntegro** e alinhado a `MIGRATIONS_BILLING_ORDER.md` |
| Documentação operacional (B3.2, B3.3) | **Consistente** com arquivos reais (autoridade: **B3.2** na ordem 020b → FE) |
| Testes locais PostgreSQL + Jest cupons | **Executados** na Fase 023-B.3 (evidência em `FASE_023_B3_RELATORIO.md`) |
| Testes Supabase JWT / staging Hosted | **Não executados** — não substituem produção real |
| **Projeto Supabase staging dedicado** | **NÃO IDENTIFICADO** de forma comprovável no repositório |
| Ambientes no repo | **Ambíguos** — múltiplos *project refs* em docs legados (ver §2) |

### Classificação final (023-C.1)

**BLOQUEADO — STAGING NÃO IDENTIFICADO**

O pacote técnico e o runbook estão prontos para **solicitar** GO, mas **não** é possível afirmar prontidão para execução em staging sem: (1) project ref de staging oficial, distinto de produção; (2) gates A–L de `FASE_023_B3_3_GATE_APROVACAO_STAGING.md`.

> **Nota:** Se a organização já possuir staging fora do repo, a classificação pode passar a **PRONTO PARA SOLICITAR GO DE EXECUÇÃO EM STAGING** após registrar ref + aprovação no gate A — **não inferido nesta fase**.

---

## 2. Identificação dos ambientes (Etapa 1)

### 2.1 Fontes inspecionadas (sem conectar ao Hosted)

| Fonte | Conteúdo relevante | Segredos |
|-------|-------------------|----------|
| `env.example` | Placeholders `seu-projeto.supabase.co`; sem staging/prod | Não expõe chaves reais |
| `AGENTS.md` | `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY` em `.env.local` | — |
| `services/supabaseService.ts` | Validação de URL exemplo | Não lido `.env.local` |
| Arquivos `.env*` no repo | Existem `.env`, `.env.local.backup` | **Não reproduzidos** neste relatório |
| `supabase/config.toml` | **Ausente** | Sem `supabase link` versionado |
| Documentação `docs/` | Vários guias operacionais com URLs `*.supabase.co` | Ver §2.2 |

**Não** foi executado: `supabase link`, `db push`, SQL Editor remoto, leitura de secrets do Dashboard.

### 2.2 Project refs — evidência documental (não classificados como staging)

| Referência | Onde aparece | Rótulo explícito staging? |
|------------|--------------|---------------------------|
| `dbugchiwqwnrnnnsszel` | Múltiplos `docs/*` (webhook Cakto, SQL, testes) | **Não** — tratado como projeto operacional principal nos guias |
| `naywfhxyjlfzqhmcklzd` | `docs/DEPLOY_WEBHOOK_MANUAL.md` (`supabase link`) | **Não** — segundo ref em doc de deploy |
| Placeholder `seu-projeto` | `env.example`, checklists | N/A |

### 2.3 Separação staging × produção

| Critério | Resultado |
|----------|-----------|
| Arquivo dedicado “staging project ref” | **Não encontrado** |
| Variável `VITE_SUPABASE_URL_STAGING` ou equivalente | **Não encontrada** |
| Dois refs distintos em docs | **Sim** → **ambiguidade** |
| Política “não usar produção como staging” | Apenas em fases 023 (gates), não em config versionada |

**Conclusão Etapa 1:** **Staging = NÃO IDENTIFICADO.** Produção/hosted operacional **não está formalmente rotulada**, mas docs apontam predominantemente para um único ref usado em operações — **risco de aplicar cupons no projeto errado** se o executor seguir docs legados sem gate A.

---

## 3. Integridade do pacote SQL (Etapa 2)

### 3.1 Existência e ordem

| Arquivo | Existe | Ordem (`MIGRATIONS_BILLING_ORDER`) |
|---------|--------|-----------------------------------|
| `020a_coupon_preview_additive.sql` | Sim | 11a |
| `020b_coupon_apply_transactional_consolidation.sql` | Sim | 11b |
| `021_coupon_rls_and_privilege_hardening.sql` | Sim | 12 |

### 3.2 Dependências

| Migration | Depende de |
|-----------|------------|
| 020a | `public.coupons`, `public.user_coupon_links`; apply legado (012 ou equivalente) **inalterado** |
| 020b | 020a; frontend que chama `validate_and_apply_coupon` (repo atual) |
| 021 | 020a + 020b; frontend **sem** SELECT/INSERT direto em tabelas cupom |

**Pré-requisito não listado em `MIGRATIONS_BILLING_ORDER`:** baseline de tabelas cupom (legado `migration_criar_sistema_cupons_cakto.sql` ou estado Hosted) — **confirmar no staging antes de 020a.**

### 3.3 Monólito 020

- `020_coupon_architecture_transactional.sql`: **ausente** no disco.
- Referências: apenas em relatórios históricos B3 (não em migrations aplicáveis).

### 3.4 Janela 020a / 020b × frontend

| Regra | Confirmação no repo |
|-------|---------------------|
| FE novo + só 020a + apply | **Incompatível** (apply legado 012 até 020b) — política R2 em B3.2 |
| FE usa `preview_coupon_code` + `validate_and_apply_coupon` | `couponService.ts`, `LoginPage.tsx` |

### 3.5 Técnica SQL (inspeção estática)

| Item | 020a | 020b | 021 |
|------|------|------|-----|
| `SECURITY DEFINER` | preview, check | validate_and_apply | — (tabelas) |
| `search_path` | `pg_catalog, public` | `pg_catalog, public` | — |
| Idempotência | constraint `unique_user_coupon_link` | `ON CONFLICT` + reaplicação | — |
| Transacionalidade | N/A (read + shim) | `FOR UPDATE`, GUC `coupon_apply`, bloco transacional função | RLS/GRANT |
| Grants apply | — | authenticated only; revoga anon/service_role | Reforço idempotente |
| Triggers legados | **Não remove** | DROP increment/decrement | — |
| FORCE RLS | — | — | **Não habilita** (comentário explícito) |

**Cosmético:** 021 L117 “também em 020” — monólito removido.

---

## 4. Matriz de testes (Etapa 3)

| Teste | Já executado? | Ambiente | Resultado | O que falta |
|-------|---------------|----------|-----------|-------------|
| `coupon_023b3_bootstrap.sql` + `integration.sql` | Sim (B3) | PG 18 local isolado `fitcoach_coupon_test_023b3` | PASSOU (`COUPON_023B3_INTEGRATION_OK`) | Repetir **não** comprova Supabase |
| `coupon_023b3_concurrent_last_slot.ps1` | Sim (B3) | 2 conexões PG local | PASSOU | Concorrência em staging + JWT |
| `run_coupon_023b3_pg_tests.ps1` | Sim (B3) | Runner local | PASSOU | Automação opcional em CI |
| `couponArchitecture.test.ts` | Sim (B3) | Jest local | PASSOU (15 testes) | — |
| `npm run build` | Sim (B3) | Local | PASSOU | — |
| `npm test` completo | Parcial | Local | FALHOU (UI `React.act`) | Fora do escopo cupom |
| `tsc --noEmit` | Não | — | NÃO EXECUTADO | Dívida conhecida |
| Smoke preview anon/auth | Não | Supabase staging | — | Pós-020a com JWT real |
| Smoke apply / reapply / concorrência | Não | Supabase staging | — | Pós-020b |
| Smoke RLS pós-021 | Não | Supabase staging | — | Queries §4 B3.2 |
| B2B / recargas regressão | Não | Supabase staging | — | Gates K B3.3 |
| E2E cadastro com cupom | Não | FE + staging | — | Após FE staging |

### Categorias

1. **PostgreSQL local:** executado — **não** equivalente a Hosted.  
2. **Unitários (Jest):** executado — mocks, sem banco.  
3. **Integração PG:** executado no harness local com stub `auth.uid()`.  
4. **JWT real Supabase:** **pendente**.  
5. **Ambiente staging:** **pendente** (bloqueado por identificação §2).

---

## 5. Diagnósticos preparados (Etapa 4)

Consultas em `FASE_023_B3_2_STAGING_OPERACIONAL.md` — cobertura:

| Tema | Seção B3.2 | Coberto? |
|------|------------|----------|
| Duplicatas `user_coupon_links` | §2.1 | Sim |
| Órfãos user/coupon | §2.2 | Sim |
| Divergência `current_uses` vs vínculos | §2.3 | Sim |
| `current_uses > max_uses` | §2.4 | Sim |
| Assinaturas / overloads RPC | §4.1 | Sim |
| EXECUTE por role | §4.2 | Sim |
| RLS + FORCE RLS flags | §4.3 (`relforcerowsecurity`) | Sim (leitura; FORCE não aplicado na 021) |
| Grants tabela | §4.3 | Sim |
| BYPASSRLS roles | §4.4 | Sim |
| `plan_divergence` | §5 | Sim |

**Não executadas remotamente. Não há resultados do staging.**

---

## 6. Situação Git (Etapa 5)

| Ferramenta | Status |
|------------|--------|
| `Git\cmd\git.exe` | OK (read-only) |
| `Git\bin\git.exe` | Falha (*fork bomb*) |

### Pacote Fase 023 (cupons)

**Novos (??):**  
`020a/020b/021`, `supabase/tests/coupon_023b3_*`, `run_coupon_023b3_pg_tests.ps1`, `couponArchitecture.test.ts`, `FASE_023_B3_*.md`, `FASE_023_C1_PRONTIDAO_STAGING.md` (este arquivo).

**Modificado (M) relacionado:** `services/couponService.ts`

**Fora do commit cupom (exemplos):** `openGym-main/`, migrations 009b–019 em massa (??), dezenas de `M` em App/chatbot/billing, `package-lock.json`, edge functions.

**Estratégia futura:** commit mínimo cupons + docs 023 — ver B3.3 §5.2 (decisão humana gate L).

---

## 7. Runbook consolidado (Etapa 6)

Autoridade de sequência: **B3.2 §7** (020b **antes** do FE).

| # | Etapa | Pré-condições | Evidência esperada | Aprovação (GO) | Parada (NO-GO) | Responsável autorização |
|---|-------|---------------|-------------------|----------------|----------------|-------------------------|
| 1 | Staging identificado | Gate A; ref ≠ produção documentada | Ata com project ref e URL (sem secrets) | DevOps + Produto | Ref ambíguo ou = prod | Direção técnica |
| 2 | Backup | Janela manutenção | ID backup + timestamp | DBA | Sem backup | DBA |
| 3 | Pré-cheques integridade | Backup OK | Exports §2 B3.2 vazios ou plano dedup | DBA | Duplicatas | DBA |
| 4 | Consumidores Cakto | Ticket aberto | Log API vazio ou inventário | Produto/Ops | Consumidor ativo sem plano | Produto |
| 5 | Aplicar **020a** | 3–4 OK; tabelas cupom existem | Migration success | DBA | Erro constraint | DBA pós-review SQL |
| 6 | Smoke preview | 020a OK | JSON `valid`/`plan` | QA | RPC erro | QA |
| 7 | Aplicar **020b** | 6 OK; **FE ainda não publicado** | Migration success | DBA | Erro apply | DBA |
| 8 | Smoke apply/reapply/concorrência | 7 OK | already_applied; 1 vínculo; contador | QA | Idempotência falha | QA + DBA |
| 9 | Publicar FE staging | 8 OK (gate I) | Build hash registrado | Release | Publicar antes de 7 | Release |
| 10 | Aplicar **021** | 9 OK; FE sem acesso direto tabelas | RLS enabled | DBA + Segurança | B2B/recarga quebrados | Segurança |
| 11 | JWT real + privilégios | 10 OK | §4 B3.2 export; smokes auth/anon | Segurança | grant incorreto | Segurança |
| 12 | B2B + recargas + monitoramento | 11 OK | Testes serviço + query §2.3 48h | Ops | Drift contador | Ops |

**Nenhuma etapa executada na 023-C.1.**

---

## 8. Pendências humanas (consolidado)

1. **Project ref staging oficial** e confirmação de isolamento vs `dbugchiwqwnrnnnsszel` / outros refs em docs.  
2. Gates **A–L** (`FASE_023_B3_3_GATE_APROVACAO_STAGING.md`) — todos sem evidência.  
3. Decisões Cakto / `check_coupon_payment_access` / `plan_divergence` / FORCE RLS (B3.3 §3).  
4. Baseline migrations **010–019** no banco alvo (ordem billing) — estado no Hosted **desconhecido** no repo.  
5. Escopo de commit Git (gate L).  
6. **GO de execução** formal (documento separado do gate B3.3).

---

## 9. Riscos remanescentes

| Risco | Nota |
|-------|------|
| Projeto errado | Docs legados com refs distintos |
| Janela 020a + FE | Mitigado por runbook; depende de disciplina Release |
| Shim Cakto | Decisão produto pendente |
| Harness ≠ Supabase Auth | JWT real obrigatório pós-deploy |
| 021 sem FORCE RLS | BYPASSRLS owner — auditar no staging |
| Overloads RPC em 021 | Validar §4.1 após apply |
| Working tree grande | Commit acidental de escopo amplo |

---

## 10. Confirmações de restrições 023-C.1

| Proibição | Cumprida |
|-----------|----------|
| Hosted / SQL escrita / migrations / deploy / commit | Sim |
| Alterar 020a/020b/021 / .env | Sim |
| Autenticar projetos desconhecidos | Sim |
| Expor tokens/keys | Sim (não reproduzidos) |

---

## 11. Próximo passo permitido

1. **Produto/DevOps:** registrar project ref de **staging** (gate A) e resolver ambiguidade de refs em docs legados.  
2. Submeter **pedido de GO de execução** com gates A–L e este relatório anexo.  
3. **Somente após GO explícito:** conectar ao staging, executar consultas read-only §2 B3.2, depois runbook §7.

**Proibido:** `db push`, aplicar SQL, publicar FE, commit.

---

*Classificação 023-C.1: **BLOQUEADO — STAGING NÃO IDENTIFICADO** (pacote técnico local: íntegro; execução staging: aguarda identificação de ambiente + GO humano).*