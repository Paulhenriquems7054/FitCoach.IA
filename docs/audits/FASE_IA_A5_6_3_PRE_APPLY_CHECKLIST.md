# IA-A.5.6.3-PRE-APPLY — Checklist e auditoria final READ-ONLY (decisão P7)

**Projeto Supabase:** `dbugchiwqwnrnnnsszel` (único dev/prod)  
**Migration:** `supabase/migrations/054_resolve_coach_context.sql` (R4)  
**Runbook:** [`FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md`](./FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md) (R4 aprovado documentalmente)

---

## 1. Resumo executivo

| Item | Conclusão |
|------|-----------|
| Auditoria local da migration 054 | **APROVADO** — estrutura, segurança, multi-tenant, B2C R4, staff T15/T16 alinhados ao repo |
| Runbook R4 | **APROVADO** — F1/F2, T15/T16, §8.x, P7 pendente explícito |
| Integração Gateway piloto | **APROVADO** — `getAICoachTip` → RPC antes de BYOK; chat legado independente |
| Evidência Hosted atual | **PENDENTE** — última prova estrutural: usuário IA-A.5.6.2 (2025-12-15); RPC ausente naquela sessão — **reconfirmar** imediatamente antes do paste |
| **Veredito geral** | **PRONTO PARA DECISÃO HUMANA** — sem bloqueador técnico local identificado; **não** equivale a autorização P7 nem apply |

**Autorização P7:** **PENDENTE**. Esta fase **não** autoriza implantação.

---

## 2. Data da auditoria

**2026-12-15** — auditoria estática local (Cursor); **nenhum** SQL remoto executado nesta fase.

---

## 3. Escopo e limitações

**Executado:** leitura de migration, runbook, documentos 5.6.x, inspeção estática de `services/ai/`, `services/coach/`, `geminiService.ts`.

**Não executado:** SQL Hosted/local, apply, rollback, deploy, alteração de arquivos pré-existentes (exceto criação deste relatório).

**Hosted:** resultados colados em IA-A.5.6.2 tratados como **evidência histórica** até nova confirmação no SQL Editor (runbook §3 P5, consulta 06).

---

## 4. Arquivos inspecionados

| Arquivo | Uso na auditoria |
|---------|------------------|
| `supabase/migrations/054_resolve_coach_context.sql` | §5 |
| `docs/audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md` | §6 |
| `docs/audits/FASE_IA_A5_6_1_PRE_VALIDACAO_IMPLANTACAO_RPC_054.md` | §7 |
| `docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md` | §7 |
| `docs/audits/FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql` | §7 |
| `docs/audits/FASE_IA_A5_6_AUDITORIA_INTEGRACAO_COACH_VIRTUAL.md` | §7, §8 |
| `services/geminiService.ts` | §8 (`getAICoachTip`) |
| `services/ai/AIGateway.ts` | §8 |
| `services/ai/providers/GeminiBYOKProvider.ts` | §8 |
| `services/ai/context/AIContextBuilder.ts` | §8 |
| `services/ai/context/coachContextHints.ts` | §8 |
| `services/coach/resolveCoachContextService.ts` | §8 |
| `services/invokeAiWithPolicy.ts` | §8 (referência BYOK) |
| `supabase/tests/resolve_coach_context_054_r2_harness.sql` | suporte §5 (25 cenários locais) |

---

## 5. Auditoria da migration 054

### 5.1 Estrutura e segurança

| Verificação | Evidência | Classificação |
|-------------|-----------|---------------|
| Assinatura `(TEXT, UUID)` | L8–11 `054_resolve_coach_context.sql` | **APROVADO** |
| Retorno `JSONB` | L12 | **APROVADO** |
| `SECURITY DEFINER` | L15 | **APROVADO** |
| `SET search_path = pg_catalog, public` | L16 | **APROVADO** |
| `auth.uid()` sem parâmetro de usuário | L19 | **APROVADO** |
| Objetos `public.*` qualificados | corpo da função | **APROVADO** |
| Não autenticado | L38–40 `NOT_AUTHENTICATED` | **APROVADO** |
| `REVOKE` PUBLIC/anon; `GRANT` authenticated | L442–444 | **APROVADO** |

### 5.2 Isolamento multi-tenant

| Verificação | Evidência | Classificação |
|-------------|-----------|---------------|
| Licenças MT filtradas por `uid`, `status='active'`, `seat_role` aluno | L191–225, L259–331 | **APROVADO** |
| Memberships staff por `uid`, `status='active'`, papéis staff | L64–178 | **APROVADO** |
| Hint inválido licença | `LICENSE_NOT_FOUND` L277–283, L210–216 | **APROVADO** |
| Hint inválido membership | `MEMBERSHIP_NOT_FOUND` L127–133 | **APROVADO** (T15) |
| Multi-vínculo | `AMBIGUOUS_COMPANY` L227–232, L301–307; legado `AMBIGUOUS_LEGACY_ACADEMY` L349–355 | **APROVADO** |
| Sem confiança em `activeHat` | RPC não referencia hat (grep repo em 054) | **APROVADO** |
| `activeHat` no cliente | UI usa hats (`auth/`); **não** entra na 054 | **APROVADO** (escopo RPC) |

### 5.3 B2C e legado (Alternativa A / R4)

| Cenário | Comportamento 054 | Classificação |
|---------|-------------------|---------------|
| 1 licença MT active, `student_self` | `student_company` (D1) | **APROVADO** L310–331 |
| Legado 1 link active + sub `active` | `legacy_b2b_academy` | **APROVADO** L358–419 |
| Sub inativa/ausente com legado | `LEGACY_SUBSCRIPTION_INACTIVE` | **APROVADO** L365–405 |
| Sem vínculos ativos | `student_b2c` | **APROVADO** L423–435 |
| Links/status inativos | não contam em `active` | **APROVADO** |

### 5.4 Staff (T15 / T16)

| Cenário | Código esperado | Evidência 054 | Classificação |
|---------|-----------------|---------------|---------------|
| owner / admin / instructor / personal_trainer | `staff_company` ok | L36, L161–178 | **APROVADO** |
| `student` + `staff_company` | `STAFF_ROLE_NOT_ALLOWED` | L91–96, L106–112, L152–158 | **APROVADO** (T16) |
| Hint empresa sem membership | `MEMBERSHIP_NOT_FOUND` | L127–133 | **APROVADO** (T15) |
| Membership revogada | `NO_ACTIVE_MEMBERSHIP` / negação staff | L115, filtros `status` | **APROVADO** |

**Testes locais documentados:** harness `resolve_coach_context_054_r2_harness.sql` — 25/25 (fase R4); **não** reproduzido nesta auditoria.

**Problemas na migration:** **nenhum** bloqueador identificado nesta leitura integral (sem alteração proposta).

---

## 6. Auditoria do runbook R4

| Verificação | Evidência (runbook) | Classificação |
|-------------|---------------------|---------------|
| F1 `aclexplode`, `acl.grantee`, PUBLIC OID 0 | §5.F POST-054-F1 | **APROVADO** |
| F2 só `anon`, `authenticated`, `service_role` | §5.F POST-054-F2 | **APROVADO** |
| Sem PUBLIC em `has_function_privilege` | §5.F comentários + SQL F2 | **APROVADO** |
| F3 auxiliar | §5.F POST-054-F3 | **APROVADO** |
| POST-054-E `rolsuper`, `rolbypassrls` | §5.E | **APROVADO** |
| T15/T16 mínimo obrigatório §9 | §6, §9 checkboxes | **APROVADO** |
| P7 pendente | cabeçalho, §3 P7, §11, §17 | **APROVADO** |
| §8.1 anon→F2, PUBLIC→F1 | §8.1 | **APROVADO** |
| §8.2 DROP §8.5, PITR §8.6 | §8.2 tabela | **APROVADO** |
| Sem autorização implícita de apply | múltiplas menções “não concedida” | **APROVADO** |

---

## 7. Compatibilidade documental

| Documento | Coerência com 054 / runbook | Notas |
|-----------|---------------------------|--------|
| IA-A.5.6.1 | Alinhado | Hosted estrutural “aptitude” — histórico |
| IA-A.5.6.2 | Alinhado | Matriz Hosted preenchida pelo usuário; **revalidar** antes P7 |
| CONSULTAS_HOSTED_READ_ONLY.sql | Alinhado | Pacote pré-apply; POST-054-* no runbook pós-apply |
| IA-A.5.6 integração Coach | Alinhado | Piloto vs chat legado; observação `CoachContextError` genérico |
| `MIGRATIONS_BILLING_ORDER.md` | **PENDENTE** | Entrada 054 proposta em 5.6.2 — **não** bloqueia apply SQL manual, mas **dívida editorial** |

**Evidência Hosted (histórica, IA-A.5.6.2):** 5 tabelas presentes; `resolve_coach_context` ausente; PG 17; BYOK `get_ai_credential_status` presente. **Estado atual:** **PENDENTE DE CONFIRMAÇÃO HUMANA** (re-run consultas 02 + 06).

---

## 8. Auditoria do fluxo AI Gateway / Coach / BYOK

| # | Pergunta | Evidência | Classificação |
|---|----------|-----------|---------------|
| 1 | `getAICoachTip` depende da 054? | `completeAI` → `GeminiBYOKProvider` → `resolveAIContextAuthorized` → `supabase.rpc('resolve_coach_context')` | **APROVADO** |
| 2 | RPC antes do BYOK? | `GeminiBYOKProvider.ts` L26 antes de `invokeAiWithPolicy` L32 | **APROVADO** |
| 3 | Contexto no prompt? | `scopeInstruction` em `AIContextBuilder.ts` L18–30, concatenado L28–29 provider | **APROVADO** |
| 4 | BYOK preservado? | `invokeAiWithPolicy` inalterado no provider | **APROVADO** |
| 5 | Fallback outro provider? | `AIGateway.ts` — sem fallback entre providers; `grep completeAI` só `geminiService` + testes | **APROVADO** |
| 6 | Falha contexto → genérico? | `geminiService.ts` L124–134 — `CoachContextError` não distinguido; fallback estático | **APROVADO** (comportamento documentado; não bloqueador apply) |
| 7 | Chat independente da 054? | `ChatbotPopup` / `assistantService` sem `completeAI`/`resolveCoachContext` (grep); BYOK direto | **APROVADO** |

**Intent piloto:** `coachContextHintsFromScope` — `student_personal` → `student_self` (`coachContextHints.ts` L10–11).

---

## 9. Condições operacionais

| Condição | Evidência necessária | Estado |
|----------|---------------------|--------|
| Projeto correto | Ref `dbugchiwqwnrnnnsszel` no Dashboard | **PENDENTE** |
| Backup | Snapshot/PITR ou dump + horário recuperável | **PENDENTE** |
| Janela de manutenção | Comunicação / janela definida (prod único) | **PENDENTE** |
| Migration integral | Arquivo repo conferido byte-a-byte no paste | **APROVADO** (leitura auditoria); **PENDENTE** confirmação executor no momento do apply |
| RPC ausente | POST-054-A ou consulta 06 A.5.6.2 **no dia** do apply | **PENDENTE** (histórico: ausente em 5.6.2) |
| Contas QA | T1–T16, smoke S1–S4 preparadas | **PENDENTE** |
| Autorização **P7** | Registro §11 runbook assinado | **PENDENTE** |

---

## 10. Divergências encontradas

| ID | Divergência | Severidade | Classificação |
|----|-------------|------------|---------------|
| D1 | `MIGRATIONS_BILLING_ORDER.md` sem linha 054 | Baixa (processo) | **PENDENTE** editorial |
| D2 | `getAICoachTip` mascara `CoachContextError` como dica genérica | Média (UX/ops) | **APROVADO** como débito conhecido; fora escopo PRE-APPLY |
| D3 | Chat legado sem RPC 054 | Arquitetural planejado | **NÃO APLICÁVEL** ao apply 054 |
| D4 | Hosted grants MT (authenticated DML em licenses) vs 023 | Segurança geral | **PENDENTE** remediação separada; 054 DEFINER |

**Nenhuma divergência REPROVADA** entre migration 054, runbook e integração piloto.

---

## 11. Riscos remanescentes

| Risco | Mitigação |
|-------|-----------|
| Apply em prod único sem backup | Runbook P2, §10 |
| Estado Hosted drift desde 5.6.2 | Re-run consultas 02/06 + POST-054 após apply |
| Multi-academia sem hint no piloto | RPC `AMBIGUOUS_COMPANY` → dica genérica |
| Owner DEFINER + BYPASSRLS | Filtros `auth.uid()` + T14/T15 pós-apply |
| Remoção acidental da RPC | `getAICoachTip` degrada |

---

## 12. Checklist para decisão humana (antes de assinar P7)

- [ ] Confirmar projeto `dbugchiwqwnrnnnsszel` no Dashboard.
- [ ] Backup/PITR documentado.
- [ ] Janela de manutenção acordada.
- [ ] Reexecutar consulta **06** (RPC ausente) no SQL Editor.
- [ ] Ler runbook R4 §4 (procedimento apply) com executor designado.
- [ ] Contas QA para T15/T16 e smoke BYOK prontas.
- [ ] Aceitar riscos §11 e fallback B2C Alternativa A no Hosted (tabelas legado presentes em 5.6.2).
- [ ] Assinar **P7** no §11 do runbook (autorização **separada** deste PRE-APPLY).
- [ ] **Não** interpretar este documento como P7.

---

## 13. Veredito final

**Classificação geral:** **PRONTO PARA DECISÃO HUMANA**

- Auditoria local **sem bloqueadores técnicos** para considerar a autorização P7.
- **Não** constitui autorização de implantação.
- **P7 permanece PENDENTE.**
- Migration 054 **não aplicada** nesta fase.
- **IA-A.5.7 não iniciada.**

Próximo passo do responsável: revisar este checklist + runbook → preencher condições §9 → decidir P7 → apply manual somente se P7 concedida.

---

## Confirmações da fase PRE-APPLY

- [x] Relatório criado: `docs/audits/FASE_IA_A5_6_3_PRE_APPLY_CHECKLIST.md`
- [x] Nenhum arquivo pré-existente alterado (somente este arquivo novo)
- [x] Nenhuma operação remota
- [x] Migration 054 e código de implementação inalterados