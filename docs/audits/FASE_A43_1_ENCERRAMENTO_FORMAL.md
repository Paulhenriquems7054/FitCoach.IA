# FASE A43.1 — Encerramento formal

**Data de encerramento:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA  
**Supabase (análise):** `dbugchiwqwnrnnnsszel`  
**Documento de referência:** `docs/audits/FASE_A43_1_FECHAMENTO_EVIDENCIAS_HOSTED.md`  
**SQL de coleta:** `docs/sql/FASE_A43_1_CONSULTAS_READONLY_FUNCOES_TRIGGERS.sql`

---

## 1. Escopo

Auditoria READ-ONLY de funções, RPCs, triggers e policies relacionados a cadastro, provisionamento e proteção da tabela `public.users`, com reconciliação entre evidências Hosted (paste do responsável) e migrations/código local.

**Fora do escopo:** implementação de correções, DDL/DML no Hosted, alteração de código de produção.

---

## 2. Evidências consideradas

| Fonte | Conteúdo |
|-------|----------|
| Paste responsável | INSPECT-PROTECT, INSPECT-INSERT-RPC, INSPECT-ASSERT (0 linhas), F-META, F-DEF, F-ACL, TRG, TRG-QA, POLICIES, CONSTRAINTS, CALLERS, etc. |
| Auditorias anteriores | A40, A41, A41.1, A42 |
| Repositório local | Migrations, serviços TS, Edge Functions (somente para cruzamento; não presumidos no Hosted) |

O agente **não** executou SQL no Hosted nesta fase.

---

## 3. Resultados confirmados no Hosted

### 3.1 Triggers

| Elemento | Resultado |
|----------|-----------|
| `on_auth_user_created` | AFTER INSERT em `auth.users` → `handle_new_user()` (habilitado `O`) |
| `trg_protect_users_billing_columns` | **Somente BEFORE UPDATE** em `public.users` |
| `update_users_updated_at` | BEFORE UPDATE |
| BEFORE INSERT em `public.users` | **Inexistente** |

### 3.2 Proteção de INSERT

- Corpo de `protect_users_billing_columns()` inclui ramo `TG_OP = 'INSERT'` e referencia `assert_users_self_service_insert`.
- O gatilho instalado **não** dispara esse ramo (somente UPDATE).
- `assert_users_self_service_insert` **não existe** (`INSPECT-ASSERT`: zero linhas).
- Policy INSERT: `Allow insert via auth trigger` com `WITH CHECK (true)`.
- `handle_new_user()` permanece ativo; INSERT em `public.users` pelo trigger **não** passa por `protect_*`.

### 3.3 Funções de risco prioritário (configuração insegura confirmada)

| Função | Evidência |
|--------|-----------|
| `create_auth_user` | SECURITY DEFINER; EXECUTE PUBLIC/anon/authenticated; insert em `auth.users` com e-mail confirmado; sem validação de identidade no corpo inspecionado |
| `insert_user_profile_after_signup` | SECURITY DEFINER; EXECUTE PUBLIC/anon/authenticated; `p_user_id` sem vínculo com `auth.uid()` no corpo inspecionado |
| INSERT direto em `public.users` | Policy permissiva + ausência de trigger BEFORE INSERT de proteção |

**Nota:** classificação como risco de configuração; **não** há afirmação de exploração consumada.

### 3.4 Stack legítima confirmada presente

RPCs de join/provisionamento/master/bootstrap alinhadas ao repositório **022+ / 026 / 029 / 033** (F-DEF). Divergências de ACL (PUBLIC/anon em preview/redeem join) documentadas como **P1**.

---

## 4. Lacunas remanescentes

| ID | Lacuna | Impacto no planejamento |
|----|--------|-------------------------|
| L-01 | `link_staff_company_membership` — não listada em F-META (F-EXIST não colado) | Convites staff — confirmar antes de Onda 3 ACL |
| L-02 | Grants por coluna / TRUNCATE — A41.1-C não colado | Matriz grants A43.2 com células PENDENTE |
| L-03 | Reference ID Dashboard — confirmação visual pelo responsável | Gate operacional pré-apply |
| L-04 | CHECK `subscription_status` Hosted: `active`, `inactive`, `expired` (sem `trial`) | Compatibilidade com TS legado que usa `trial` — analisado na A43.2 |

---

## 5. Classificação final

**FASE A43.1 — APROVADA COM RESSALVAS / ENCERRADA PARA FINS DE PLANEJAMENTO.**

| Critério | Atendido |
|----------|----------|
| Triggers e gap função×gatilho | Sim |
| Funções P0 caracterizadas | Sim |
| Assert ausente confirmado | Sim |
| Lacunas documentadas | Sim |
| Pronto para A43.2 | Sim |

---

## 6. Declarações explícitas

- Este encerramento **não** representa aprovação de segurança do ambiente Hosted.
- Este encerramento **não** autoriza implantação de correções.
- A implementação requer fase posterior com GO explícito, staging e rollback.

---

## 7. Próximo passo autorizado

**FASE A43.2** — planejamento técnico de correções (somente documentação).