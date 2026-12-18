# IA-A.5.6.5 — Verificação operacional pré-apply da RPC 054

**Data:** 2026-12-15  
**Migration:** `supabase/migrations/054_resolve_coach_context.sql`  
**Projeto (ref. documental):** `dbugchiwqwnrnnnsszel`  
**Referências:** runbook R4, PRE-APPLY checklist, `docs/MIGRATIONS_BILLING_ORDER.md` (ordem 47)

Esta fase **não** concede **P7** nem autoriza apply.

---

## Tabela de requisitos

| Requisito | Estado | Evidência | Ação necessária |
|-----------|--------|-----------|-----------------|
| **P1** — Identificação do projeto | **PENDENTE** | Ref `dbugchiwqwnrnnnsszel` em runbook §3 P1, PRE-APPLY, `FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`, `MIGRATIONS_BILLING_ORDER.md` L56; `supabase/.temp/project-ref` e `linked-project.json` (link CLI local). **Não** lido `.env.local` (segredos). Config template `env.example` é genérico. | No **momento do apply**, confirmar no Dashboard Settings que a ref da URL é `dbugchiwqwnrnnnsszel`. Confirmar que `VITE_SUPABASE_URL` do build de produção aponta ao mesmo host. |
| **P2** — Backup recente | **PENDENTE** | Runbook exige P2; PRE-APPLY §9 = pendente. Existe evidência de backup em **2025-12-14** só para janela BYOK (`FASE_IA_A6_EVIDENCIA_APPLY.md`) — **não** comprova backup imediato antes da 054. | Responsável: snapshot/PITR ou dump lógico **antes** do paste da 054; anotar ID/horário no §11 do runbook. |
| **P3** — Janela de manutenção | **PENDENTE** | Nenhum registro de janela datada para apply 054 no repositório. | Definir e comunicar janela (prod único). |
| **P4** — Integridade da migration | **CONFIRMADO** | Arquivo presente: `supabase/migrations/054_resolve_coach_context.sql` (444 linhas; cabeçalho R4; REVOKE/GRANT L442–444). **SHA-256:** `31FB7E267D04FFDDBA09E7D8CB35043B79F38AE6C7488A775771D2ECDAC8F8E6`. Inventário ordem **47** em `MIGRATIONS_BILLING_ORDER.md`. Conteúdo alinhado ao runbook R4 (assinatura, DEFINER, intents). Arquivo **não** inspecionado byte-a-byte nesta fase além do hash. | No apply: colar **integral**; conferir hash se desejado; registrar hash/commit no §11. |
| **P5** — RPC ausente no Hosted | **PENDENTE** | Última evidência direta: IA-A.5.6.2 consulta **06** → `function_exists: false` e 09-E `resolve_coach_context` false (**2025-12-15**, usuário no SQL Editor). **Pode estar desatualizada.** | Executar **manualmente** no SQL Editor (READ-ONLY): ver bloco abaixo. Esperado **antes** do apply: `function_exists = false`. |
| **P6** — Alterações concorrentes (Git) | **PENDENTE** | `git` **indisponível** no PATH do ambiente do auditor (2026-12-15). Não foi possível `git status` / `git diff`. | Responsável: `git status` e revisar mudanças em `054`, `MIGRATIONS_BILLING_ORDER.md`, `docs/audits/*` antes do apply; não descartar trabalho local. |
| **P8** — Dependências Hosted | **PENDENTE** | **Histórico (5.6.2):** 5 tabelas + colunas 054 + âncoras MT/legado/BYOK — **COMPATÍVEL**. **Atual:** não revalidado nesta fase. Drifts documentados (grants DML, FK legado parcial). | Reexecutar consultas **02 + 03 + 10** de `FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql` no dia do apply (opcional 02 antes do paste). |
| **P9** — Estrutura BYOK | **CONFIRMADO** (estrutural) / **PENDENTE** (operacional) | IA-A.6 (2025-12-14): pacote 030–052 + `get_ai_credential_status` no catálogo. 5.6.2 09-E: `get_ai_credential_status` = true. Fluxo piloto: `getAICoachTip` → `completeAI` → `GeminiBYOKProvider` L26 `resolveAIContextAuthorized` **antes** de `invokeAiWithPolicy` L32 (`services/ai/providers/GeminiBYOKProvider.ts`). | Pós-054: smoke **P9b**; não testar credenciais nesta fase. |
| **P9b** — Smoke pós-apply (plano) | **NÃO APLICÁVEL** (pré-apply) | Plano extraído do runbook R4 — ver § **Plano P9b** abaixo. | Executar **somente após** apply bem-sucedido e POST-054-A–G. |

---

## P5 — Consulta manual (READ-ONLY) para confirmar ausência da RPC

Copiar **um bloco** no SQL Editor do projeto correto. **Não** chamar a função.

```sql
-- IA-A.5.6.5 — Confirmar ausência pré-apply (runbook POST-054-A)
SELECT EXISTS (
  SELECT 1
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'resolve_coach_context'
) AS function_exists;
```

**Interpretação:** `function_exists = false` → prosseguir com checklist P2/P3/P7. `true` → **interromper** (drift ou apply prévio); inspecionar runbook §8.2.

Opcional (reuso A.5.6.2 consulta 09-E última linha):

```sql
SELECT EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context'
) AS resolve_coach_context_exists;
```

---

## P8 — Síntese dependências (evidência IA-A.5.6.2)

| Dependência | Status na auditoria 5.6.2 | Status atual 5.6.5 |
|-------------|---------------------------|---------------------|
| `company_licenses` + colunas 054 | Comprovado Hosted | **Histórico** — reconfirmar se janela longa |
| `company_memberships` | Comprovado Hosted | **Histórico** |
| `student_academy_links` / `academy_subscriptions` | Comprovado Hosted | **Histórico** |
| `get_user_company_links` | Âncora presente | **Histórico** |
| `resolve_coach_context` | Ausente | **PENDENTE** refresh (P5) |

---

## Plano P9b — Testes operacionais pós-apply (não executar agora)

### Catálogo SQL (runbook §5)

1. POST-054-A — existência e assinatura  
2. POST-054-C — SECURITY DEFINER  
3. POST-054-D — search_path  
4. POST-054-E — owner / `rolsuper` / `rolbypassrls`  
5. POST-054-F1/F2/F3 — ACL (PUBLIC em F1; roles em F2)  
6. POST-054-G — tabelas dependentes  

### QA funcional mínimo (runbook §9)

T1, T2, T5, T8, T12a, T13a–d, T14, **T15**, **T16** (contas de teste autorizadas).

### Smoke `getAICoachTip` (runbook §7)

S1–S4: Home, RPC 200, BYOK proxy, sem vazamento de credenciais nos logs/rede.

---

## P7 e pendências documentais

| Item | Estado |
|------|--------|
| **P7** (autorização apply) | **PENDENTE** |
| **D1** (inventário 054) | **Corrigida** (IA-A.5.6.4, ordem 47) |
| **D2** (`CoachContextError` → dica genérica) | Débito UX; **não** bloqueia decisão P7 |

---

## Veredito final

**AINDA NÃO PRONTO PARA DECISÃO P7**

Motivo: condições operacionais **P1** (confirmação Dashboard/runtime), **P2**, **P3**, **P5** (refresh Hosted) e **P6** (Git local) permanecem **PENDENTES**. Base técnica local e documental (P4, inventário, runbook, PRE-APPLY) está **CONFIRMADA**.

**Não** classificar como **BLOQUEADO** — sem bloqueador técnico novo identificado nesta verificação.

Quando P2, P3, P5 e confirmação P1 estiverem satisfeitas, o responsável pode passar a **PRONTO PARA DECISÃO P7** (decisão humana, não apply automático).

---

## Confirmações finais (fase 5.6.5)

- [x] Migration **054 não foi aplicada** nesta fase  
- [x] **Nenhum SQL remoto** executado  
- [x] **Nenhum deploy** realizado  
- [x] **Nenhum commit ou push** realizado  
- [x] **IA-A.5.7 não iniciada**  
- [x] **Nenhuma autorização P7 concedida**  

Aguardar revisão humana deste relatório antes de qualquer apply.