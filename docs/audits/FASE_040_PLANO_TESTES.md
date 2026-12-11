# FASE 040 — Plano de testes

**Data:** 2026-12-03  
**Escopo:** cenários para homologação **pós** correções; executar em **staging** com papéis reais Supabase Auth.

Suítes existentes a estender: `services/__tests__/`, `supabase/tests/017_*`, `015_*`, `014_*`.

---

## 1. Isolamento entre duas academias (A e B)

| # | Pré-condição | Ação | Resultado esperado |
|---|--------------|------|-------------------|
| T-01 | Aluno só em A | SELECT invites via REST como aluno A | Não vê convites de B |
| T-02 | Convite B pending | Aluno A tenta UPDATE invite B | Negado (RLS ou sem grant) |
| T-03 | authenticated | SELECT companies join_code direto | Negado ou vazio |
| T-04 | Staff A | link_staff com convite de B | RPC falha |

---

## 2. Aluno em múltiplas academias

| # | Ação | Esperado |
|---|------|----------|
| T-10 | Redeem join A; depois join B com vagas | Dois `company_memberships` active |
| T-11 | `get_user_company_links()` | Lista A e B |
| T-12 | Consumo IA com `p_company_id` A | Débito só em `company_monthly_usage` A |
| T-13 | Índice 013 **confirmado no Hosted** (EV-12); segundo vínculo `active` | Deve **falhar** UNIQUE até M-5.4; pós-migração T-13b = OK |

---

## 3. Aluno + personal trainer

| # | Ação | Esperado |
|---|------|----------|
| T-20 | Aluno redeem join academia A | membership student, license consome vaga |
| T-21 | PT redeem / link staff em tenant PT | membership staff/PT sem consumir vaga aluno |
| T-22 | Mesmo uid ambos vínculos | Autorização contextual por `company_id` ativo |

---

## 4. Funcionário sem consumo de vaga

| # | Ação | Esperado |
|---|------|----------|
| T-30 | link_staff role instructor | `company_memberships.consumes_seat = false` |
| T-31 | Contagem vagas | `count_company_student_licenses` inalterada |

---

## 5. Capacidade — concorrência

| # | Ação | Esperado |
|---|------|----------|
| T-40 | Última vaga; 2 redeems paralelos | 1 sucesso, 1 `no_seats` / equivalente |
| T-41 | Repetir redeem mesmo code | Idempotente ou erro controlado |
| T-42 | join_code_attempts rate limit | Bloqueio após N falhas (022) |

---

## 6. Tentativa alterar plano pelo cliente

| # | Ação | Esperado |
|---|------|----------|
| T-50 | PATCH `users.plan_type` premium | Trigger billing bloqueia |
| T-51 | INSERT `user_subscriptions` | Negado (pós M-1.2) |
| T-52 | RPC cupom com código válido | Só via `validate_and_apply_coupon` autenticado |

---

## 7. Criação de administrador por usuário comum

| # | Ação | Esperado |
|---|------|----------|
| T-60 | INSERT users gym_role=admin | Trigger 018 falha |
| T-61 | UPDATE username para dev123 | Não ganha acesso companies (pós M-2.3) |
| T-62 | INSERT platform_admin_roles client | Negado |
| T-63 | Signup metadata role admin | Ignorado / free only |

---

## 8. Migração de dados para outro usuário

| # | Ação | Esperado |
|---|------|----------|
| T-70 | `migrate_weight_history` com p_user_id alheio | Negado (pós M-1.6) |
| T-71 | INSERT weight_history user_id alheio | RLS falha |

---

## 9. Convite administrativo por e-mail

| # | Ação | Esperado |
|---|------|----------|
| T-80 | Enviar invite Auth admin academia | E-mail recebido; link único |
| T-81 | Destinatário define senha | Conta auth própria |
| T-82 | Não usar join code como login | Join só adesão |

*Produto ainda ausente — testes **falham** hoje; referência aceitação Fase 7.*

---

## 10. Pagamentos

| # | Cenário | Esperado |
|---|---------|----------|
| T-90 | Webhook Cakto pago duplicado | Idempotência; não duplica crédito |
| T-91 | Webhook Stripe rejected | Sem mudança plano |
| T-92 | `apply_paid_recharge` segundo clique | `duplicate` |
| T-93 | Recarga outro user_id | Negado |

---

## 11. Expiração de assinatura

| # | Cenário | Esperado |
|---|---------|----------|
| T-100 | B2C renewal Edge | Status atualizado; sem revoke_public RPC |
| T-101 | Empresa B2B expirada | Licença revogada **sem** bloquear aluno multi-vínculo em B ativa |
| T-102 | Trial expirado | TrialExpiredChecker UI |

---

## 12. Histórico e isolamento treino

| # | Ação | Esperado |
|---|------|----------|
| T-110 | Treino salvo contexto empresa A | Não visível ao trocar contexto B na UI |
| T-111 | Chat migrado | Escopo user_id correto |

---

## 13. REG — segurança RPC (regressão SEC)

| RPC | Teste |
|-----|-------|
| `revoke_expired_subscriptions` | anon/authenticated → permission denied |
| `reset_*` | idem |
| `verificar_limite_antes_uso` | uid terceiro → denied (025) |
| `validate_master_code` | anon denied (pós 022b) |
| `get_active_licenses_count` | autenticado só vê contagem permitida por RLS EV-08 (não esperar total global cross-tenant) |

Automatizar em `services/__tests__/` com mocks supabase; staging com PostgREST real.

---

## 13b. Coleta pré-implementação (Fase 040.2)

Antes dos testes de staging, o proprietário deve executar [FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql) e devolver IDs (checklist em [FASE_040_2_FECHAMENTO_PENDENCIAS.md](./FASE_040_2_FECHAMENTO_PENDENCIAS.md) §10).

---

## 14. Ordem de execução sugerida

1. REG SEC (T-13.x) após Fase 1.  
2. Multi-tenant (T-10–22) após Fase 4.  
3. Pagamentos (T-90–93) contínuo.  
4. Produto Auth (T-80–82) após Fase 7.

---

## 15. Dados de teste

- 2 empresas `companies` com limites distintos.  
- 4 usuários Auth: owner A, aluno X, aluno Y, intruso Z.  
- **Não** commitar seeds com secrets; usar env staging.

---

## 16. Rastreabilidade

| Teste | Mitiga risco (FASE_040_MATRIZ) |
|-------|--------------------------------|
| T-01–04 | R-040-01 |
| T-50–51 | R-040-02 |
| T-13 REG revoke | R-040-03 |
| T-61 | R-040-04 |
| T-40–42 | R-040-07, R-040-08 |
| T-70 | R-040-09 |