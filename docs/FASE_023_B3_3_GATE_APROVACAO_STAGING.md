# FASE 023-B.3.3 — Gate de aprovação para staging (cupons)

**Data:** 2025-11-24  
**Modo:** READ-ONLY (revisão documental + Git consultivo).  
**Autorização de implantação:** **NÃO** — este documento somente prepara o pedido de **GO humano**.

### Atualização Fase 023-C.1.3 (Gate A — reprovação)

| Item | Registro |
|------|----------|
| Candidato `dbugchiwqwnrnnnsszel` | Confirmado **PRODUÇÃO FITCOACH.IA** — **reprovado como staging** |
| Gate **A** | ✗ **Não aprovado** (staging inexistente; produção bloqueada para apply 023) |
| Gates **B–L** | ☐ Pendentes |
| GO de execução | **Não concedido** |
| Referência | `FASE_023_C1_3_BLOQUEIO_PRODUCAO.md`, `FASE_023_STAGING_IDENTIFICATION.md` §1b |

---

## 1. Resumo executivo

O pacote técnico local das migrations **020a**, **020b** e **021**, procedimentos em `FASE_023_B3_2_STAGING_OPERACIONAL.md`, testes PostgreSQL isolados (relatório 023-B.3) e alinhamento do frontend no repositório (`preview_coupon_code`, `validate_and_apply_coupon`) estão **consistentes com os arquivos SQL atuais**, salvo **inconsistências documentais** entre relatórios (ordem FE vs 020b — ver §1.1).

Após **023-C.1.3:** não há projeto staging elegível; gate **A** está **reprovado**. Demais gates (B–L) permanecem pendentes. **Não** aplicar 020a–021 em `dbugchiwqwnrnnnsszel`.

### Classificação final (023-B.3.3 + C1.3)

| Classificação | Significado |
|---------------|-------------|
| **APROVADA PARA SOLICITAR GO HUMANO** (pacote SQL local) | Artefatos prontos; **execução bloqueada** até staging distinto |
| **BLOQUEADA — PRODUÇÃO PROTEGIDA** (C1.3) | `dbugchiwqwnrnnnsszel` = produção; **não** usar como staging |

---

### 1.1 Confronto pacote operacional × arquivos reais (Etapa 1)

| Item | Estado | Observação |
|------|--------|------------|
| Migrations `020a`, `020b`, `021` existem em `supabase/migrations/` | OK | Conteúdo lido integralmente nesta fase |
| Monólito `020_coupon_architecture_transactional.sql` | Ausente | Substituído por 020a+020b; não há arquivo residual |
| Ordem em `MIGRATIONS_BILLING_ORDER.md` (11a, 11b, 12) | OK | Alinhada com nomes reais dos arquivos |
| Runner `supabase/tests/run_coupon_023b3_pg_tests.ps1` | OK | Referenciado em B3.2 e B3; presente no repo (não rastreado Git) |
| Queries §2–§4 em B3.2 | OK | SQL read-only válido em PostgreSQL |
| Smoke “repetir harness” (B3.2 passo 7) | **Ressalva** | Harness usa stub `auth.uid()` local; staging exige **repetição com JWT real** (passo 10) |
| Pré-requisito tabelas cupons | **Incompleto em docs** | `MIGRATIONS_BILLING_ORDER` não cita baseline `user_coupon_links` / `coupons` (legado `migration_criar_*` ou Hosted existente); 020a **falha** se `user_coupon_links` ausente |
| **Inconsistência de sequência FE** | **Atenção** | `FASE_023_B3_RELATORIO.md` §I (passos 3–4): sugere **deploy FE antes de 020b**. `FASE_023_B3_2` R2 e plano §7: **020b antes do FE**. **Autoridade operacional: B3.2** (fecha janela 020a+FE) |
| `FASE_023_B3_RELATORIO.md` §D linha “Deploy seguro só 020a antes do FE” | **Conflito** | Aceitável só para **preview**; **não** para apply com FE novo |
| Comentário 021 L117 “também em 020” | **Cosmético** | Monólito 020 removido; referência histórica apenas |
| Edge para staging passo 11 B2B/recargas | OK | Funções nomeadas existem nas migrations 011/012/021 |

---

## 2. Evidências verificadas (somente repositório / Git local)

| Evidência | Fonte | Escopo |
|-----------|--------|--------|
| Separação 020a (aditiva) / 020b (consolidação) | Arquivos SQL | Repo local |
| Testes PG integração + concorrência PASSOU | `FASE_023_B3_RELATORIO.md` §F | PG 18 isolado, **não** Supabase staging |
| `couponArchitecture.test.ts` PASSOU | Idem §F | Jest local |
| `npm run build` PASSOU | Idem §F | Build local |
| Sem `.rpc('check_coupon_payment_access')` no TS | Grep repo (B3.1/B3.2) | App apenas |
| Sem Edge Function cupom check | `supabase/functions/` grep | Repo |
| Git `cmd\git.exe` status/diff | Esta fase §5 | Working tree |
| Hosted / staging / backup / logs API | — | **Não verificado** |

---

## 3. Matriz de decisões de negócio pendentes (Etapa 2)

*Não inventar decisões. Responsável sugerido: Produto / Operação / Segurança conforme linha.*

### 3.1 Consumidores externos de `check_coupon_payment_access`

| | |
|--|--|
| **Evidência disponível** | Repo: RPC só em SQL legado + 020a shim; zero chamadas TS/Edge no repo. |
| **Não comprovado** | Logs Supabase 30–90d; BI/n8n/Retool; scripts SQL salvos fora do repo. |
| **Risco de erro** | Aplicar 020a quebra integrações que dependem de `coupon_id`, contadores ou erros Cakto granulares. |
| **Decisão humana** | **Produto + Ops:** inventariar consumidores externos e registrar “nenhum” ou plano de migração. |

### 3.2 Impacto da remoção dos campos Cakto (no shim 020a)

| | |
|--|--|
| **Evidência disponível** | Legado retornava `cakto_customer_id`, `linked_accounts_count`, `max_linked_accounts`, `current_uses`, `max_uses`, `coupon_id` (`migration_criar_sistema_cupons_cakto.sql`). Shim 020a: apenas `success`, `plan_linked`, `message`, `error: CUPOM_INVALIDO`. |
| **Não comprovado** | Se negócio ainda usa esses campos em operação ou suporte. |
| **Risco de erro** | Falsos positivos de “cupom válido” sem checagem de limite de contas Cakto. |
| **Decisão humana** | **Produto:** aceitar perda de semântica Cakto na RPC ou exigir RPC dedicada antes do 020a. |

### 3.3 Manter validação `cakto_customer_id` e `linked_accounts`

| | |
|--|--|
| **Evidência disponível** | `preview_coupon_code` **não** lê campos Cakto; webhooks Cakto no app usam outros fluxos (`cakto-webhook`, billing). |
| **Não comprovado** | Volume de cupons com `cakto_customer_id` populado no banco staging/prod. |
| **Risco de erro** | Habilitar signup além do limite comercial acordado com Cakto. |
| **Decisão humana** | **Produto + Operação Cakto:** manter só webhooks vs reintroduzir regra (fora do escopo 020a atual). |

### 3.4 Procedimento `plan_divergence`

| | |
|--|--|
| **Evidência disponível** | 020b devolve `plan_divergence` sem `UPDATE` em reaplicação; query §5 em B3.2; `LoginPage` só loga warning. |
| **Não comprovado** | SLA de correção; responsável (suporte vs engenharia). |
| **Risco de erro** | Usuários com plano incorreto e sem correção. |
| **Decisão humana** | **Produto/Suporte:** política manual + ticket (GUC `coupon_apply` / service_role). |

### 3.5 Critério necessidade de FORCE RLS

| | |
|--|--|
| **Evidência disponível** | 021 **não** habilita FORCE; comentário explícito; DEFINER + owner pode bypass RLS sem FORCE. |
| **Não comprovado** | `relowner`, `BYPASSRLS`, política de segurança FitCoach no projeto Supabase real. |
| **Risco de erro** | Ativar FORCE sem ajustar owners quebra RPCs; não ativar deixa superfície teórica de bypass. |
| **Decisão humana** | **Segurança/DBA:** FORCE RLS sim/não após queries §4.3–4.4 **no staging**. |

---

## 4. Análise de rollback (Etapa 3 — não executada)

### 4.1 Após 020a

| Dimensão | Conteúdo |
|----------|----------|
| **Alterações** | `CREATE OR REPLACE` `preview_coupon_code`, `check_coupon_payment_access`; possível `ADD CONSTRAINT unique_user_coupon_link`. |
| **Dados modificados** | Nenhum em tabelas (só DDL/funções). Constraint pode falhar se já existir duplicata (pré-check obrigatório). |
| **Reversível sem backup** | `DROP FUNCTION` preview + check; constraint pode permanecer (inofensiva se íntegra). |
| **Irreversível** | N/A, salvo se constraint aplicada após deduplicação destrutiva (não prevista na 020a). |
| **Riscos** | Consumidores externos passam a usar shim sem perceber. |
| **Recuperação recomendada** | Restore funções legadas do backup pré-020a ou redeploy SQL legado documentado. |

### 4.2 Após 020b

| Dimensão | Conteúdo |
|----------|----------|
| **Alterações** | `DROP TRIGGER` increment/decrement; `DROP FUNCTION` increment/decrement; nova `validate_and_apply_coupon`; novos vínculos em `user_coupon_links` e incrementos em `current_uses` / `users` por uso real. |
| **Dados modificados** | Linhas em `user_coupon_links`, `coupons.current_uses`, `users.plan_type` / `subscription_status`. |
| **Reversível sem backup** | Parcial: restaurar função 012 + recriar triggers de `migration_criar_*` **se** contadores reconciliados. |
| **Irreversível sem backup** | Vínculos já criados; usos consumidos; planos já aplicados; **triggers removidos** não voltam sozinhos. |
| **Riscos** | Reverter para 012 **sem** remover vínculos → drift contador vs links; reaplicar triggers com links existentes → **risco de contagem dupla** se triggers voltarem com modelo 020b ainda parcial. |
| **Recuperação recomendada** | **Preferir restore backup pré-020b**; alternativa: congelar cupons, audit §2.3, restaurar funções + triggers só após reconciliação aprovada. |

### 4.3 Após 021

| Dimensão | Conteúdo |
|----------|----------|
| **Alterações** | `ENABLE ROW LEVEL SECURITY`; `REVOKE ALL` em `coupons` / `user_coupon_links` para PUBLIC/anon/authenticated; reforço EXECUTE RPCs. |
| **Dados modificados** | Privilégios e flags RLS, não linhas de negócio. |
| **Reversível sem backup** | Possível mas trabalhoso: `DISABLE ROW LEVEL SECURITY` + restaurar GRANTs inventariados no pré-021. |
| **Irreversível sem backup** | Erro humano em REVOKE de RPC errada (overload) pode exigir restore. |
| **Riscos** | B2B/recarga/webhook se grants incorretos. |
| **Recuperação recomendada** | Restore backup pré-021 ou script de GRANT baseado no export §4.2 **do próprio staging**. |

### 4.4 Após publicação do frontend (staging)

| Dimensão | Conteúdo |
|----------|----------|
| **Alterações** | Artefato estático/hosting; usuários podem cadastrar e aplicar cupom via novo fluxo. |
| **Dados modificados** | Mesmos que 020b em uso real. |
| **Reversível** | Rollback de **deploy** do FE para build anterior. |
| **Irreversível sem compensação** | Cupons já aplicados no banco durante janela FE novo + DB misto. |
| **Riscos** | FE novo + só 020a (se violar R2) → duplo consumo legado. |
| **Recuperação recomendada** | Reverter FE primeiro; depois avaliar restore DB se inconsistência. |

---

## 5. Estado Git (Etapa 4)

| Ferramenta | Resultado |
|------------|-----------|
| `Git\bin\git.exe` | Falha (*fork bomb*) — **não usar** |
| `Git\cmd\git.exe` | **OK** para consultas read-only nesta fase |

### 5.1 Pacote Fase 023 (cupons) — inventário

**Rastreados com diff (M):**

- `services/couponService.ts`
- `services/supabaseService.ts`
- `pages/LoginPage.tsx`

**Novos não rastreados (??) — núcleo 023-B.3:**

- `supabase/migrations/020a_coupon_preview_additive.sql`
- `supabase/migrations/020b_coupon_apply_transactional_consolidation.sql`
- `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql`
- `supabase/tests/coupon_023b3_bootstrap.sql`
- `supabase/tests/coupon_023b3_integration.sql`
- `supabase/tests/coupon_023b3_concurrent_last_slot.ps1`
- `supabase/tests/run_coupon_023b3_pg_tests.ps1`
- `services/__tests__/couponArchitecture.test.ts`
- `docs/FASE_023_B3_RELATORIO.md`
- `docs/FASE_023_B3_2_STAGING_OPERACIONAL.md`
- `docs/FASE_023_B3_3_GATE_APROVACAO_STAGING.md` (este arquivo)
- `docs/MIGRATIONS_BILLING_ORDER.md` (?? — possivelmente doc novo ou fora do índice)

**Relacionados indiretamente (M):** `components/InviteCodeEntry.tsx`, demais billing/auth — **não** devem entrar em commit mínimo de cupons sem revisão.

**Fora do escopo 023 (exemplos ??):** `openGym-main/`, grande bloco de migrations 009b–019, `services/__tests__/*` amplo, múltiplos `docs/FASE_018*`, `package-lock.json`, edge functions, etc.

### 5.2 Estratégia de commit futura (proposta — não executada)

| Incluir no commit “023 cupons” | Excluir até revisão separada |
|-------------------------------|------------------------------|
| 020a, 020b, 021 | Migrations 010–019 em massa |
| Testes cupom + `couponService` + trechos `LoginPage`/`supabaseService` cupom | `openGym-main/`, lockfiles |
| Docs FASE_023 + `MIGRATIONS_BILLING_ORDER` | Refactors amplos App/chatbot |

**Gate L:** decisão de Release/Dev sobre escopo do commit — **pendente humano**.

---

## 6. Checklist de aprovação humana (Etapa 5)

*Nenhum item marcado como concluído — sem evidência de execução no staging/Hosted.*

| Gate | Descrição | Concluído? | Evidência exigida (ausente hoje) |
|------|-----------|------------|----------------------------------|
| **A** | Projeto staging exclusivo identificado e autorizado | ✗ **Reprovado (C1.3)** | `dbugchiwqwnrnnnsszel` = produção; **não** elegível staging. Exigir ref **≠** produção + registro Seção 1 STAGING_IDENTIFICATION |
| **B** | Backup concluído e comprovado | ☐ | ID snapshot/PITR + timestamp |
| **C** | Duplicatas e integridade (§2 B3.2) executadas e aprovadas | ☐ | Export/results SQL staging |
| **D** | Consumidores externos Cakto investigados | ☐ | Ticket + logs API ou declaração assinada “zero consumidor” |
| **E** | Decisão `cakto_customer_id` documentada | ☐ | Ata/decisão Produto §3.2–3.3 |
| **F** | Rollback revisado e aprovado | ☐ | Aprovação DBA/Release do §4 deste doc |
| **G** | 020a+020b aprovadas **mesmo ciclo** | ☐ | Ata de janela + proibição FE entre 020a e 020b |
| **H** | Smokes preview/apply/reapply/concorrência definidos | ☐ | Roteiro QA assinado (B3.2 §1 + JWT) |
| **I** | Frontend staging **somente após 020b** | ☐ | Gate Release vinculado ao smoke 020b |
| **J** | 021 + validação privilégios aprovadas | ☐ | Sign-off Segurança após queries §4 staging |
| **K** | JWT real + B2B/recargas previstos | ☐ | Plano de teste com casos e responsáveis |
| **L** | Estratégia isolamento commit aprovada | ☐ | §5.2 acordada por Dev |

---

## 7. Critérios de parada (NO-GO)

Impedir execução e escalar se:

1. Projeto staging ≠ projeto aprovado no gate A.  
2. Backup ausente ou não restaurável (gate B).  
3. Duplicatas em `user_coupon_links` (gate C).  
4. Consumidor externo `check_coupon` ativo sem plano (gate D).  
5. Decisão Cakto pendente com cupons `cakto_customer_id` em uso (gates E + produto).  
6. Tentativa de publicar FE antes do smoke 020b (gate I).  
7. Falha em apply idempotente, concorrência ou B2B/recarga pós-021 (gates H, K).  
8. Grants/RLS divergentes do esperado (gate J).  
9. Violação da regra **020a + FE novo sem 020b** (política R2 B3.2).  
10. **Qualquer apply 020a/020b/021 em `dbugchiwqwnrnnnsszel`** sem staging e GO (bloqueio C1.3).

---

## 8. Próximo passo permitido

| Permitido agora | Proibido até GO explícito |
|-----------------|----------------------------|
| Submeter este pacote aos responsáveis (A–L) | Aplicar 020a/020b/021 em qualquer Supabase |
| Agendar reunião de GO com matriz §3 | Publicar FE staging |
| Executar consultas **read-only** no staging quando A aprovado | Commit/push (fora de decisão L) |
| Corrigir **documentação** divergente (RELATORIO §I vs B3.2) em fase editável futura | FORCE RLS ou correções automáticas de dados |

**Após todos os gates A–L com evidência anexada:** emitir documento de **GO humano** separado (não substituído por este).

---

## 9. Confirmação de restrições 023-B.3.3

| Restrição | Cumprida |
|-----------|----------|
| SQL de escrita / Hosted / apply migrations | Sim — não executado |
| Alterar 020a/020b/021 | Sim — não alterado |
| Commit / push | Sim — não executado |
| FORCE RLS | Sim — não habilitado |

---

*Fase 023-B.3.3 — gate documental; classificação: **APROVADA PARA SOLICITAR GO HUMANO**.*