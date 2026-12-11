# FASE 024.8.3 — Auditoria independente das migrations 024/025 e pendências multiacademia

**Projeto:** FitCoach.IA  
**Tipo:** Auditoria READ-ONLY  
**Referências:** 024.7, 024.8.1, 024.8.2, `MIGRATIONS_BILLING_ORDER.md`  
**Data:** 2026-11-24  
**Hosted:** **não consultado**

---

## A. Resumo executivo

| Item | Conclusão |
|------|-----------|
| Migration **024** (repositório) | Substitui RPC 013 por stubs — **bloqueio backend de adesão aluno via 013** *após apply* |
| Migration **025** (repositório) | Introduz uso por `company_id`, recria consumo/limites e enriquece RPC 017 |
| Estado no Hosted | **NÃO VERIFICADO** — 013 e assinaturas 016 podem permanecer ativas |
| App pós-024.8.2 | Envia `p_company_id`; validação dupla cliente + RPC (pós-025) |
| Pendências app | `AdminDashboardPage`, `subscriptionValidationMiddleware`, `gymApiKeyService` singulares |
| **Veredicto** | **APROVADO COM RESSALVAS** (pacote local auditável; **não** liberar apply em produção sem corrigir achados P1 abaixo) |

**Arquivos examinados (amostra direta):** migrations 013, 016, 017, 022, 022b, 023, 023b, 024, 025; serviços `academiaLimitsService`, `consumptionCompanyContext`, `companyStudentService`, `subscriptionValidationMiddleware`, `gymApiKeyService`; `AdminDashboardPage.tsx`; testes `usageConsumptionSecurity`, `consumptionCompanyContext`, `platformAuthorization`, `activationCodeService`, `userCompanyLinksService`; relatórios 024.7–024.8.2.

---

## B. Auditoria migration 024

### B.1 Objetos alterados

| Objeto | Alteração |
|--------|-----------|
| `preview_academy_activation_code(TEXT)` | `CREATE OR REPLACE` → JSON `valid: false`, `deprecated_use_join_code` |
| `redeem_academy_activation_code(TEXT)` | Exige `auth.uid()`; retorna `ok: false` + `deprecated_use_join_code` (sem INSERT em `student_academy_links`) |

### B.2 Permissões (evidência REPOSITÓRIO)

```22:47:supabase/migrations/024_deprecate_rpc_013_student_adhesion.sql
REVOKE ALL ... FROM PUBLIC;
REVOKE ALL ... FROM anon;
GRANT EXECUTE ... TO authenticated;
```

- **Preview** não exige login (comportamento aceitável; não vaza metadados sensíveis).
- **Redeem** exige autenticado; não concede vínculo.

### B.3 Eficácia contra adesão aluno (pós-apply)

| Pergunta | Resposta |
|----------|----------|
| Bloqueio no backend? | **Sim**, na função substituída — não há caminho mutável 013 para criar link |
| Só no frontend? | **Não** (024 é SQL; app já não chama RPC 013) |
| Caminhos alternativos de adesão aluno | `redeem_company_join_code` (022/023), join oficial |
| Staff / convites | **Não alterados** por 024 |
| B2C cupons/pagamentos | **Não alterados** |
| Histórico 013 | Tabelas `student_academy_links` / `academy_subscriptions` preservadas |

### B.4 Dependências

- Requer funções **013/014** existentes (substituição in-place).
- **Não depende** de 022+ para o stub; adesão oficial join exige 022+ já aplicado no ambiente.

### B.5 Idempotência

- `CREATE OR REPLACE` — reexecutável.

### B.6 Riscos

| Risco | Sev. | Nota |
|-------|------|------|
| Hosted sem 024 → 013 legado ativo | **P0** | INFERÊNCIA — bypass até apply |
| Jobs `service_role` que chamavam redeem 013 | **P2** | NÃO VERIFICADO consumidores |
| Bloqueio indevido de operações legítimas | **Baixo** | Só afeta preview/redeem 013; não cupom B2C |

---

## C. Auditoria migration 025

### C.1 Tabela `company_monthly_usage`

| Aspeto | Evidência |
|--------|-----------|
| Chave | `UNIQUE (user_id, company_id, periodo_mes)` |
| RLS | `ENABLE ROW LEVEL SECURITY`; **sem policies** para `authenticated` |
| Grants | `REVOKE ALL` PUBLIC/anon/authenticated; `GRANT` service_role |
| Isolamento | Mutação prevista só via RPC `SECURITY DEFINER` |

**Lacuna:** sem índice explícito além da UNIQUE (adequado para ponto de leitura).

### C.2 Funções auxiliares

| Função | Uso | Grants |
|--------|-----|--------|
| `user_has_active_student_license` | Valida consumo/limite | REVOKE PUBLIC/anon; **sem GRANT authenticated** |
| `user_has_active_company_membership` | Definida; **não usada** nas RPCs consumo | Sem GRANT cliente |
| `link_staff_company_membership` | Convite staff (app) | **GRANT authenticated** |

**Achado P1:** `link_staff_company_membership` permite que qualquer usuário autenticado insira/atualize **própria** membership em **qualquer** `p_company_id` conhecido, **sem** validar convite, owner ou papel emitente. Cenário: enumeração/guess de UUID → auto-promoção staff.

### C.3 `verificar_limite_antes_uso` (4 parâmetros)

| Requisito | Atendido? |
|-----------|-----------|
| `p_company_id` obrigatório para aluno academia | **Sim** (NULL → erro ou demo) |
| Sem fallback `academias_id` | **Sim** |
| Vínculo | `user_has_active_student_license` |
| Limites | `companies.limite_*`, `status = active` |
| Uso mensal | `company_monthly_usage` por tenant |
| Demo B2C | `p_company_id` NULL + `modo_demo` (< 3 interações) |
| `p_user_id` ≠ `auth.uid()` | Negado (exceto `service_role`) |
| `saldo_voz_extra` | Lido de `users`; somado ao limite voz na **verificação** |

**Assinatura:** `DROP` da versão 3-arg (016) — **quebra** clientes Hosted que ainda chamam sem 4º parâmetro até deploy app+SQL coordenado.

### C.4 `academy_consume_usage` (3 parâmetros)

| Requisito | Atendido? |
|-----------|-----------|
| Valida licença | **Sim** |
| Revalida limite via `verificar_limite_antes_uso` | **Sim** |
| Atualiza `company_monthly_usage` | **Sim** (texto/imagem/voz) |
| Demo sem company | Atualiza `interacoes_demo_usadas` em `users` |
| Débito `saldo_voz_extra` em `users` | **Não** — só incrementa `uso_voz_minutos` em `company_monthly_usage` |

**Achado P1:** lógica de voz da 016 debitava `saldo_voz_extra` na linha `users` quando o pacote mensal excedia; 025 **não** replica esse débito — possível uso além do comercial após esgotar `limite_voz` da company.

**Achado P2:** ausência de `FOR UPDATE` em `company_monthly_usage` entre verificar e consumir — corrida TOCTOU sob concorrência (classificar teste SQL: **NÃO EXECUTADO**).

### C.5 RPC 017 `get_platform_authorization_context`

- Acrescenta `company_licenses` e `company_memberships` (ativos).
- Mantém `gym_id`, `gym_role`, `tenant_role` em `users` (legado).
- `auth.uid()` fixo — sem `p_company_id` arbitrário do cliente.
- `search_path = pg_catalog, public` na 025 (melhor que 017 original `public` only).
- **Não** valida “tenant ativo” — retorna todos os vínculos (adequado para UI; autorização por tenant continua nos consumers).

### C.6 Demais objetos

- `consume_b2c_voice_seconds` / `consume_b2c_text_message` (016): **inalterados** na 025 — B2C preservado (REPOSITÓRIO).
- `company_licenses` / `company_memberships`: 023 REVOKE mutação cliente; SELECT `authenticated` em licenças (023 L73).

---

## D. Segurança das RPCs (024 + 025)

| RPC | SECURITY DEFINER | auth.uid() | Risco cliente passa tenant alheio |
|-----|------------------|------------|-----------------------------------|
| preview/redeem 013 (024) | Sim | redeem sim | N/A (sem mutação) |
| verificar_limite | Sim | Sim | `p_company_id` validado por licença **do caller** |
| academy_consume | Sim | Sim | Idem |
| get_platform_authorization_context | Sim | Sim | Sem parâmetro user/company |
| link_staff_company_membership | Sim | Sim | **P1** — company_id livre |
| get_user_company_links (023) | Sim | Sim | OK |

**Cliente (`academiaLimitsService`):** revalida `userHasCompanyAccess` antes do RPC quando há `companyId` resolvido — defesa em profundidade; **não substitui** correção de `link_staff`.

---

## E. RLS e isolamento

### E.1 `company_monthly_usage`

- Cliente **não** lê tabela diretamente — isolamento depende das RPCs (REPOSITÓRIO).

### E.2 `company_licenses` (políticas legadas em `migration_criar_companies_licenses.sql`)

| Política | Critério |
|----------|----------|
| `Company admins can view licenses` | `owner_id` **ou** `users.gym_role = 'admin'` **e** `users.gym_id = c.id::text` |
| `Users can view own license` | `user_id = auth.uid()` |

**Achado P1:** admin staff com `company_memberships` em B, mas `gym_id` legado em A, **não** enxerga licenças de B via SELECT — `listCompanyStudents` pode retornar vazio e cair no **IndexedDB** (dados errados/offline).

**NÃO VERIFICADO:** se políticas legadas ou 023 prevalecem no Hosted real.

### E.3 `company_memberships`

- 022: `GRANT SELECT` authenticated; mutação via RPCs / service_role.

### E.4 Isolamento A/B (consumo)

- Pós-025, contadores por `(user_id, company_id, mês)` — **modelo correto** no repositório.
- Pré-apply Hosted: consumo ainda pode usar 016/`academias_id` singular — **INFERÊNCIA**.

---

## F. Ordem e dependências das migrations

```mermaid
flowchart TD
  M013[013 academy RPC] --> M014[014 protection]
  M014 --> M024[024 deprecate 013]
  M016[016 consumo] --> M025[025 multi tenant usage]
  M017[017 platform auth] --> M025
  M022[022 join code] --> M022b[022b hardening]
  M022b --> M023[023 seat_role links]
  M023 --> M023b[023b master owner]
  M023 --> M025
  M023b --> M024
```

| Ordem doc | Arquivo | 025 depende? | Efeito colateral |
|-----------|---------|--------------|------------------|
| 4 | 013 | Indireto 024 | 013 substituída por 024 |
| 7 | 016 | **Sim** | DROP assinaturas 2/3 args |
| 8 | 017 | **Sim** | Substitui `get_platform_authorization_context` |
| 13–16 | 022–023b | **Sim** | Tabelas licença/membership |
| 17 | 024 | 013 existe | Stubs 013 |
| 18 | 025 | 016, 017, 023 | Nova tabela + RPCs |

**Compatibilidade legado:**

- Aluno multi: licenças múltiplas (023) + uso por company (025) — coerente.
- `users.uso_*` globais: 025 **não** sincroniza espelho (comentário “opcional” sem UPDATE) — métricas legadas podem divergir (**P2**).
- Tipagem `gym_id` TEXT vs `company_id` UUID — app converte strings.

**Recomendação:** não aplicar 025 sem 023 (licenças/`seat_role`); não aplicar 024 sem plano de rollback 013; aplicar app e SQL na **mesma janela**.

---

## G. AdminDashboardPage

| Tema | Evidência |
|------|-----------|
| Tenant | `user.gymId` ou `'default-gym'` (dev) — **sem** `useActiveCompany` |
| Consultas | `getAllStudents(gymIdToUse)`, métricas `fetchAiUsageSummary(gymId)` |
| API keys | `getAllGymsWithApiConfig`, edita por `gym.gymId` |
| Autorização | `useAuthorizationFlags` / platform dev — não membership por company ativa |

**Classificação:** **P1** — admin multi-academia opera no tenant legado singular; listagem cloud corrigida em `StudentManagementPage` **não** replicada aqui.

---

## H. subscriptionValidationMiddleware

```155:158:services/subscriptionValidationMiddleware.ts
    if (user.gym_id) {
      return await validateGymSubscription(user.gym_id);
    }
```

| Problema | Impacto |
|----------|---------|
| Um único `gym_id` | Aluno com licença em B e `gym_id` A valida assinatura errada |
| Ignora `company_licenses` | **P1** |
| Uso no app | Poucos imports diretos; risco onde `useSubscriptionAccess` for usado |

---

## I. gymApiKeyService

| Trecho | Mecanismo |
|--------|-----------|
| `autoSetupGymApiKey` L204–219 | `users.gym_role === 'admin'` **e** `users.gym_id` |
| `updateGymApiKey` | `.eq('id', gymId)` sem checar membership |
| Chave no cliente | `getGymApiKey` não retorna secret ao front (OK) |

**P1:** owner/admin por `company_memberships` sem `gym_id` alinhado não configura chave; admin com `gym_id` de A pode alterar chave de A enquanto UI mostra B.

---

## J. Gestão de alunos e IndexedDB

| Camada | Comportamento |
|--------|----------------|
| `listCompanyStudents` | `company_licenses` + `users.in(id)` — **sem** checagem staff no serviço (depende RLS) |
| `getAllStudents` | Cloud primeiro; se vazio → `getStudentsByGymId` IndexedDB |
| Risco | Staff sem policy → lista vazia → **fallback local** pode exibir alunos de outro gym demo (**P1**) |

**Isolamento A/B:** cloud OK *se* RLS filtrar; fallback IDB **não** multi-tenant (**P1**).

---

## K. Testes e lacunas

| Cenário | Existente | Executado nesta fase | Tipo |
|---------|-----------|----------------------|------|
| Consumo com `p_company_id` | Parcial (`usageConsumptionSecurity` mock) | Não re-run obrigatório | Mock |
| RPC 017 memberships | `platformAuthorization.test` mocks antigos | Não cobre `company_licenses` JSON 025 | Mock |
| 2 academias / tenant switch | `consumptionCompanyContext.test` | DOCUMENTAÇÃO PASS 024.8.2 | Mock |
| `link_staff` abuso | **Ausente** | — | — |
| Voz + `saldo_voz_extra` | **Ausente** | — | — |
| RLS listagem alunos | **Ausente** | — | NÃO EXECUTADO (Hosted) |
| Concorrência consumo | **Ausente** | — | NÃO EXECUTADO |
| RPC 013 bloqueada SQL | **Ausente** | — | NÃO EXECUTADO |
| E2E isolamento A/B | **Ausente** | — | — |

---

## L. Matriz de riscos

### P0

| ID | Achado | Evidência | Cenário | Recomendação |
|----|--------|-----------|---------|--------------|
| L-P0-1 | RPC 013 ativa no Hosted sem 024 | 013 original no repo; 024 só local | POST redeem 013 autenticado | Apply 024 + smoke |
| L-P0-2 | App envia `p_company_id` com Hosted só em 016 | Assinatura RPC diverge | Erro operacional / fallback imprevisível | Coordenar deploy 025 + app |

### P1

| ID | Achado | Recomendação |
|----|--------|--------------|
| L-P1-1 | `link_staff_company_membership` sem prova de convite | Exigir token/invite RPC ou service_role |
| L-P1-2 | Voz sem débito `saldo_voz_extra` no consume 025 | Portar lógica 016 para branch `p_company_id` |
| L-P1-3 | RLS licenças usa `gym_id` singular | Policy por `company_memberships` / owner |
| L-P1-4 | Fallback IndexedDB após cloud vazio | Não fazer fallback se staff autenticado cloud |
| L-P1-5 | AdminDashboard / validation / API keys singulares | Integrar `activeCompanyId` + links |
| L-P1-6 | TOCTOU consumo mensal | `FOR UPDATE` em `company_monthly_usage` ou única RPC atômica |

### P2

| ID | Achado |
|----|--------|
| L-P2-1 | `users.uso_*` não espelhados após consume 025 |
| L-P2-3 | `user_has_active_company_membership` morta no SQL |
| L-P2-4 | `PreconfiguredWorkoutsPage` sem tenant explícito |

### P3

| ID | Achado |
|----|--------|
| L-P3-1 | Comentários/search_path homogenizar 017 legado |
| L-P3-2 | Testes UI `React.act` |

---

## M. Plano de correção (sugerido 024.8.4)

1. **025b (local):** endurecer `link_staff` (validar invite pendente ou membership emitida por owner RPC).
2. **025b:** consumo voz com débito `saldo_voz_extra`; transação com lock em `company_monthly_usage`.
3. **RLS:** policy SELECT `company_licenses` para staff via `company_memberships`.
4. **App:** AdminDashboard + middleware + gymApiKey + desabilitar fallback IDB para staff.
5. **Hosted (fase futura, autorizada):** apply 024 → smoke 013; apply 025 → smoke consumo duas companies.
6. **Testes:** SQL staging concorrência; teste negação `link_staff` arbitrário.

---

## N. Limitações e evidências

| Afirmação | Classificação |
|-----------|----------------|
| Conteúdo migrations 024/025 | **REPOSITÓRIO** |
| 013 desativada em produção | **NÃO VERIFICADO** |
| RLS efetiva no Hosted | **NÃO VERIFICADO** |
| Testes Jest PASS | **DOCUMENTAÇÃO** (024.8.2) |
| Bypass 013 pós-024 no repo | **REPOSITÓRIO** |
| Staff auto-membership | **REPOSITÓRIO** (025 L79–115) |

---

## O. Veredicto

### **APROVADO COM RESSALVAS**

**Justificativa:** As migrations **024** e **025** no repositório cumprem a **intenção** de bloquear adesão 013 no backend e de separar consumo/limites por `company_id`, com grants em geral conservadores e validação de licença nas RPCs de uso. Porém, **não** estão prontas para apply em produção sem: (1) confirmação Hosted, (2) correção de `link_staff_company_membership`, (3) paridade da lógica de voz com `saldo_voz_extra`, (4) alinhamento RLS/policies com `company_memberships`, e (5) remediação das pendências de app singulares documentadas em 024.8.1/024.8.2.

O estado multiacademia no **app** permanece **APROVADO COM RESSALVAS** (024.8.2); o **pacote SQL 024/025** recebe o mesmo veredicto nesta auditoria independente.

---

*Fim FASE 024.8.3 — nenhum arquivo de código alterado nesta fase.*