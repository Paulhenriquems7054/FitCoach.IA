# FASE 024.8.4 — Implementação de remediação multiacademia

**Data:** 2025-11-24  
**Modo:** somente repositório local  
**Veredicto:** **APROVADO COM RESSALVAS**

---

## A. Resumo executivo

Remediação dos achados P1/P2 da auditoria **024.8.3**: `link_staff_company_membership` passa a exigir convite válido (migration **025b**); consumo de voz realinha franquia mensal por tenant com débito de `saldo_voz_extra` no titular e serialização `FOR UPDATE` em `company_monthly_usage`; camadas de app (dashboard admin, assinatura, API key, listagem de alunos) passam a validar tenant ativo e vínculos em vez de depender só de `gym_id` / fallback IndexedDB.

**Limitações:** nenhuma SQL aplicada no Hosted; concorrência PostgreSQL real não exercitada localmente; `verificar_limite_antes_uso` mantém leitura sem lock (checagem final permanece em `academy_consume_usage`).

---

## B. Arquivos criados e modificados

| Arquivo | Ação |
|---------|------|
| `supabase/migrations/025b_remediation_multiacademy_security.sql` | **Criado** |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Item 19 (025b) |
| `services/inviteService.ts` | RPC com `p_invite_code`; falha se membership não criar |
| `services/companyStudentService.ts` | Checagem staff/admin antes de listar |
| `services/studentManagementService.ts` | `getAllStudents` sem fallback IndexedDB por padrão |
| `services/gymApiKeyService.ts` | Autorização platform admin / owner-admin da company |
| `services/subscriptionValidationMiddleware.ts` | Licenças multiacademia + `validateGymSubscriptionForCurrentUser` |
| `services/userCompanyLinksService.ts` | Papéis staff ampliados (trainer, receptionist, personal) |
| `pages/AdminDashboardPage.tsx` | `useActiveCompany` + staff gym id |
| `pages/StudentManagementPage.tsx` | `allowLocalFallback` só demo `default-gym` |
| `services/__tests__/linkStaffMembershipSecurity.test.ts` | **Criado** |
| `services/__tests__/studentListingSecurity.test.ts` | **Criado** |
| `services/__tests__/subscriptionValidationMultiAcademy.test.ts` | **Criado** |
| `services/__tests__/usageConsumptionSecurity.test.ts` | Ampliado |
| `docs/FASE_024_8_4_IMPLEMENTACAO_REMEDIACAO_MULTIACADEMIA.md` | Este relatório |

**Contexto lido:** `FASE_024_8_3`, `024_8_2`, `024_8_1`, `FASE_024_7_IMPLEMENTACAO_MULTIACADEMIA_RPC013.md`, `MIGRATIONS_BILLING_ORDER.md`, migrations 013–025.

---

## C. Correção A — `link_staff_company_membership`

- Assinatura antiga `(UUID, TEXT)` **removida** (DROP).
- Nova assinatura: `(p_company_id, p_role, p_invite_code)`.
- Valida: auth, convite `pending`, não expirado, empresa e papel compatíveis com o convite.
- Marca convite `accepted` na mesma transação (`FOR UPDATE` na linha do convite).
- `inviteService.acceptInvite` chama o RPC **antes** de atualizar perfil e **propaga erro** se falhar.
- Aluno continua bloqueado (`use_join_code`).

---

## D. Correção B — voz e `saldo_voz_extra`

**Regra comercial documentada (025b):**

1. Contadores mensais por **(user_id, company_id, periodo_mes)** em `company_monthly_usage`.
2. Texto/imagem: só contra limites do plano da **company** no mês.
3. Voz: consumo primeiro contra `limite_voz` da company no registro mensal; overflow debita **`users.saldo_voz_extra`** do titular autenticado (recarga B2C global ao usuário, não por tenant).
4. `p_company_id = NULL`: demo (≤3 interações) ou `COMPANY_REQUIRED`; B2C pleno continua via RPCs **016** `consume_b2c_*` no cliente.

---

## E. Correção C — concorrência (TOCTOU)

- `academy_consume_usage`: `INSERT … ON CONFLICT` + `SELECT … FOR UPDATE` na linha de uso mensal; revalidação de limite sob lock; para voz, `users` também em `FOR UPDATE` ao debitar extra.
- **`verificar_limite_antes_uso` não alterada** (janela TOCTOU residual na pré-checação; débito efetivo protegido no consume).
- Testes de concorrência real PostgreSQL: **não executados** (limitação explícita).

---

## F. AdminDashboardPage

- Integração `useActiveCompany` / `isAuthorizedStaffAt`.
- Staff sem academia ativa autorizada: mensagem de erro (não usa `default-gym` silencioso).
- `getAllStudents` com `allowLocalFallback` apenas para demo `default-gym` (platform ops).
- Métricas de IA usam `activeCompanyId` quando aplicável.

---

## G. subscriptionValidationMiddleware

- `validateUserAccess`: prioriza **licenças ativas** de `get_user_company_links` antes de `gym_id` legado.
- `validateGymSubscriptionForCurrentUser`: valida assinatura da company **e** vínculo do usuário autenticado (licença aluno ou staff/membership admin).
- `requireActiveSubscription(gymId)` usa validação com tenant.

---

## H. gymApiKeyService

- `updateGymApiKey`: exige super admin de plataforma ou admin/owner da company via `get_platform_authorization_context`.

---

## I. Listagem de alunos e IndexedDB

- `listCompanyStudents`: nega listagem sem staff/admin na company (exceto super admin).
- `getAllStudents`: cloud vazio → lista vazia; IndexedDB só com `allowLocalFallback: true` (demo explícito).
- Cloud vazio **não** concede acesso a dados locais em fluxos de staff normais.

---

## J. Compatibilidade das migrations

| Ordem | Arquivo | Notas 024.8.4 |
|-------|---------|----------------|
| 013–024 | Inalterados | 024 continua stub 013 no repo |
| 025 | Base multi-tenant | **Não editado** (histórico) |
| **025b** | Remediação | Depende de 025; substitui assinatura `link_staff`; substitui corpo `academy_consume_usage` |

- B2C: consumo sem company no RPC 025/025b exige licença; rotas B2C legadas em 016 permanecem no código cliente.
- Cakto/Stripe: sem alteração de webhooks nesta fase.

---

## K. Testes e resultados

### Aprovados (mocks / serviços)

- `linkStaffMembershipSecurity.test.ts` — PASS  
- `studentListingSecurity.test.ts` — PASS  
- `subscriptionValidationMultiAcademy.test.ts` — PASS  
- `usageConsumptionSecurity.test.ts` — PASS (4 casos)  
- `userCompanyLinksService.test.ts` — PASS  

### Reprovados / pré-existentes

- Suíte UI (`React.act`): **falha pré-existente** (Toast, Card, etc.) ao rodar `npm test` completo.

### Não executados

- Concorrência `FOR UPDATE` em PostgreSQL staging/real  
- RLS Hosted pós-apply 024/025/025b  
- `tsc --noEmit` global (dívida de tipos conhecida)

### Build

- `npm run build` — **PASS**

---

## L. Pendências e riscos residuais

| ID | Risco | Prioridade |
|----|-------|------------|
| R1 | 025b não aplicada no Hosted — abuso `link_staff` antigo pode persistir em produção | P0 |
| R2 | Tabela `invites` não versionada em `supabase/migrations/` (só docs) — validar schema no staging antes do apply 025b | P1 |
| R3 | `verificar_limite_antes_uso` sem lock — UX pode mostrar “pode usar” e consume falhar sob carga | P2 |
| R4 | RLS `company_licenses` legado `gym_id` (auditoria 024.8.3) — não tratado nesta fase | P2 |
| R5 | AdminDashboard / outras páginas ainda com `user.gymId` em trechos secundários (import CSV, etc.) | P3 |

---

## M. Matriz P0/P1/P2/P3

| Item | Antes | Depois (local) |
|------|-------|----------------|
| link_staff arbitrário | P1 aberto | P1 mitigado **após apply 025b** |
| Voz sem saldo_extra | P1 aberto | P1 mitigado no SQL 025b |
| TOCTOU consume | P2 aberto | P2 mitigado no consume; verificar ainda P2 |
| IndexedDB como auth | P1 app | P1 mitigado (fallback opt-in) |
| Admin singular gymId | P2 app | P2 parcial (dashboard principal) |

---

## N. Próxima etapa recomendada

1. Apply **024 → 025 → 025b** em **staging** com smoke de convite staff, consumo voz (plano + extra) e duas requisições paralelas de consumo.  
2. Confirmar schema `invites` e grants RLS.  
3. Teste de penetração: RPC `link_staff` com UUID alheio (deve falhar).  
4. Alinhar RLS listagem `company_licenses` com memberships (onda seguinte).

---

## O. Confirmação operacional

- **Sem** conexão ao Supabase Hosted.  
- **Sem** apply de migrations remotas.  
- **Sem** commit, push ou deploy nesta entrega.  
- **Sem** exposição de secrets.

---

## Classificação final

**APROVADO COM RESSALVAS** — correções coerentes no repositório e build verde; eficácia em produção depende de apply ordenado no Hosted, validação SQL real e fechamento de pendências RLS/UX listadas acima.