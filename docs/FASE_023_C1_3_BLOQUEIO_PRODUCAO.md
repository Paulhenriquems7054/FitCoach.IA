# FASE 023-C.1.3 — Bloqueio formal: produção ≠ staging

**Data do registro:** 2025-11-24  
**Classificação:** **BLOQUEADA — PRODUÇÃO PROTEGIDA / STAGING NÃO DISPONÍVEL**  
**Autorização de implantação:** **NENHUMA**

---

## 1. Identificação do projeto de produção (confirmada)

| Campo | Valor |
|-------|--------|
| Project Ref | `dbugchiwqwnrnnnsszel` |
| Project URL | `https://dbugchiwqwnrnnnsszel.supabase.co` |
| Finalidade confirmada | **PRODUÇÃO DO FITCOACH.IA** |
| Responsável pela confirmação | Responsável pelo projeto |
| Data da confirmação | 2025-11-24 (Fase 023-C.1.3) |
| Evidência | Declaração formal do responsável nesta fase (sem credenciais) |
| Outro projeto Supabase de produção | **Não existe** (Reference ID diferente) — segundo responsável |

**Este projeto não deve receber as migrations 020a, 020b ou 021 da Fase 023 até existir staging isolado e GO humano explícito para o ambiente correto.**

---

## 2. Motivo da reprovação como staging

| Motivo | Detalhe |
|--------|---------|
| M1 | Finalidade confirmada = **produção**; política 023 exige staging **distinto** de produção (gates A, C1, C1.2). |
| M2 | Documentação e webhooks do repositório referenciam amplamente este ref para operação (Cakto, Edge Functions). |
| M3 | Não há segundo projeto hoje para homologar cupons sem risco a usuários, billing e integrações. |
| M4 | Fase 023-C.1.2 classificou candidato como **informações insuficientes**; C1.3 **fecha** que o único projeto conhecido como produção **não** substitui staging. |

**Resultado:** `dbugchiwqwnrnnnsszel` = **NÃO ELEGÍVEL PARA STAGING** (Fase 023).

---

## 3. Riscos de aplicar migrations de cupons em produção (sem staging)

| Risco | Impacto |
|-------|---------|
| R-RLS-021 | `021` revoga acesso cliente a `coupons` / `user_coupon_links` — quebra imediata se algum fluxo legado ainda acessar tabelas. |
| R-020b | Troca de `validate_and_apply_coupon` + remoção de triggers — alteração de contagem e idempotência em dados reais. |
| R-JANELA | Publicar FE novo com 020a sem 020b — duplo consumo de cupom (documentado B3.2). |
| R-WEBHOOK | Edge Functions e webhooks Cakto/Stripe no mesmo projeto — regressão de pagamento. |
| R-ROLLBACK | Vínculos `user_coupon_links` e planos aplicados — recuperação sem backup é parcial. |
| R-DADOS | Usuários e cupons reais — sem rehearsal em ambiente isolado. |

**Decisão operacional:** **proibir** `db push`, SQL apply manual ou dashboard migrate contra `dbugchiwqwnrnnnsszel` para o pacote 020a–021 até novo gate A com **outro** Project Ref.

---

## 4. Estado atual do pacote SQL (inspeção local — C1.3)

| Artefato | Estado (somente disco, sem Hosted) |
|----------|-------------------------------------|
| `supabase/migrations/020a_coupon_preview_additive.sql` | Presente — **não alterada nesta fase** |
| `supabase/migrations/020b_coupon_apply_transactional_consolidation.sql` | Presente — **não alterada nesta fase** |
| `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql` | Presente — **não alterada nesta fase** |
| Aplicação no Supabase Hosted | **Nenhuma** nesta fase |
| Deploy frontend / Edge | **Nenhum** nesta fase |

Testes PostgreSQL locais (Fase 023-B.3) **não** substituem validação no futuro staging.

---

## 5. Alternativas para ambiente isolado (documental — não executadas)

### A. Segundo projeto Supabase

- Criar projeto novo na organização quando houver **cota/plano** e aprovação de custo.
- Configurar `VITE_SUPABASE_URL` apenas no deploy **staging**; produção permanece em `dbugchiwqwnrnnnsszel`.
- Replicar secrets de Edge **somente** se necessário para smoke; webhooks Cakto **não** devem apontar para staging sem ambiente de pagamento de teste.

### B. Supabase local (CLI + Docker)

- `supabase start` quando Docker estiver disponível (indisponível em ambiente dev documentado B3).
- Aplicar migrations em ordem `MIGRATIONS_BILLING_ORDER.md` + 020a/020b/021 em banco local.
- Limitação: JWT Auth real, webhooks externos e paridade exata com Hosted — smoke parcial; complementar com staging Hosted quando existir.

### C. PostgreSQL / Supabase isolado alternativo

- Continuar harness `supabase/tests/run_coupon_023b3_pg_tests.ps1` (PG 18 local) para regressão SQL.
- Qualquer outro Hosted **deve** ter ref documentado em `FASE_023_STAGING_IDENTIFICATION.md` Seção 1 e **≠** `dbugchiwqwnrnnnsszel`.

**Nenhuma alternativa foi provisionada na C1.3.**

---

## 6. Condições para retomar a Fase 023

1. **Staging identificado:** Project Ref **diferente** de `dbugchiwqwnrnnnsszel`, preenchido em `FASE_023_STAGING_IDENTIFICATION.md` Seção 1 + aprovações.  
2. **Gate A** aprovado com evidência (não reutilizar produção).  
3. Gates **B–L** (`FASE_023_B3_3_GATE_APROVACAO_STAGING.md`) conforme evidência.  
4. **GO humano de execução** (documento separado) — não confundir com esta fase.  
5. Runbook `FASE_023_B3_2_STAGING_OPERACIONAL.md` no projeto staging correto.  
6. Esclarecimento refs legados (`naywfhxyjlfzqhmcklzd`, etc.) se ainda referenciados em operações.

---

## 7. Bloqueio operacional explícito

| Ação | Contra `dbugchiwqwnrnnnsszel` |
|------|------------------------------|
| Aplicar 020a / 020b / 021 | **PROIBIDO** até staging disponível + GO |
| `supabase db push` | **PROIBIDO** (pacote cupons) |
| Publicar FE que aplica cupom contra este ref em teste de migration | **PROIBIDO** sem staging |
| Consultas read-only de diagnóstico | Somente com política interna e **fora** desta fase se necessário |

---

## 8. Confirmações da fase 023-C.1.3

| Restrição | Cumprida |
|-----------|----------|
| Sem conexão Supabase / SQL / migrations / deploy | Sim |
| Sem alterar `.env` ou produção | Sim |
| Sem modificar 020a/020b/021 | Sim |
| Sem commit/push | Sim |

---

*Produção protegida. Staging Fase 023 permanece indisponível até novo projeto ou ambiente isolado aprovado.*