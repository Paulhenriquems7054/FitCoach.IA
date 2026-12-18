# FASE IA-A.5.6.2 — Validação READ-ONLY do schema Hosted e decisão arquitetural da RPC 054

**Data:** 2025-12-15  
**Modo:** READ-ONLY no Cursor — consultas preparadas para execução **manual** no SQL Editor.  
**Arquivo SQL:** [`FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`](./FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql)

---

## 1. Resumo executivo

| Item | Estado |
|------|--------|
| Migration 054 local | Revisada (R4); **não aplicada** no Hosted |
| Schema Hosted (deps 054) | **COMPATÍVEL** — tabelas/colunas/índices âncora **comprovados** (consultas 02–03, 05, 10) |
| `resolve_coach_context` Hosted | **Ausente** (`function_exists: false`) — esperado pré-deploy |
| Histórico migrations | **INCONCLUSIVO** — schema `supabase_migrations` ausente |
| Fallback `student_b2c` | Tabelas legado **presentes** — risco “máscara de instalação incompleta” **baixo** neste Hosted |
| `getAICoachTip` | RPC ausente hoje ⇒ fallback estático; **após 054** liberará contexto real (BYOK mantido) |
| **Veredito estrutural** | **APTITUDE CONFIRMADA** para apply 054 — **autorização operacional** (backup/janela) ainda **pendente** |
| Próximo passo | Decisão humana → apply migration 054 → checklist pós (consultas 06–07 reexecutar) |

---

## 2. Inventário de dependências (esperado pela 054)

Fonte: `054_resolve_coach_context.sql` + migrations 012b, 013, 014, 015, 023, 040 (049 sem dependência direta).

### 2.1 Tabelas e uso

| Tabela | Usada em intent | Colunas lidas |
|--------|-----------------|---------------|
| `company_licenses` | `student_self`, `student_company` | `user_id`, `company_id`, `status`, `seat_role` |
| `company_memberships` | `staff_company` | `user_id`, `company_id`, `role`, `status` |
| `student_academy_links` | `student_self` (legado) | `student_user_id`, `academy_subscription_id`, `status` |
| `academy_subscriptions` | `student_self` (R4 fail-closed) | `id`, `status` |
| `companies` | — | **Não consultada** pela 054 (FK de memberships) |

### 2.2 Valores esperados no código 054

| Campo | Valores / regras |
|-------|------------------|
| `company_licenses.status` | `'active'` |
| `company_licenses.seat_role` | `NULL` ou `'student'` conta como aluno; outros papéis ignorados para aluno |
| `company_memberships.status` | `'active'` |
| `company_memberships.role` (staff) | `owner`, `admin`, `instructor`, `personal_trainer` (array na 054; CHECK 040 inclui também `student`) |
| `student_academy_links.status` | `'active'` |
| `academy_subscriptions.status` | exatamente `'active'` (R4; `IS DISTINCT FROM 'active'` nega) |

### 2.3 Constraints de referência (repo)

| Migration | Destaque |
|-----------|----------|
| **012b** | FK `student_academy_links.academy_subscription_id` → `academy_subscriptions`; CHECK status link; índice único **um active** por aluno |
| **013** | RLS; RPC de adesão; sem INSERT cliente em links |
| **014** | Proteção `activation_code`; `get_student_academy_access` |
| **015** | **REVOKE SELECT** em `student_academy_links` para `authenticated` — cliente não lê tabela; 054 lê como **DEFINER** |
| **023** | `seat_role` NOT NULL + CHECK em banco “completo”; **043** Hosted pode operar sem coluna — 054 tolera `NULL` |
| **040** | `company_memberships` + CHECK role/status |

### 2.4 `auth.uid()`

Obrigatório em runtime (JWT `authenticated`). Sem sessão ⇒ `NOT_AUTHENTICATED` (JSONB).

### 2.5 Índices relevantes (performance, não correção)

- `company_licenses`: `user_id`, `company_id`, `status`, `seat_role`
- `company_memberships`: `user_id`, `company_id`
- `student_academy_links`: `student_user_id`, `academy_subscription_id`; único partial `active`
- `academy_subscriptions`: `status`

### 2.6 RLS (compatibilidade)

A 054 é **SECURITY DEFINER** com filtros `auth.uid()`. RLS do invocador não deve bloquear leituras internas se o **owner** da função consegue ler as tabelas. Após **015**, ausência de `GRANT SELECT` em `student_academy_links` para `authenticated` é **esperada** e **compatível**.

---

## 3. Consultas e interpretação

### 3.1 Como executar

1. Abrir **Supabase Dashboard** → projeto `dbugchiwqwnrnnnsszel` → **SQL Editor**.
2. Abrir `FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`.
3. Copiar **um bloco** por vez (entre comentários `CONSULTA NN`); executar; salvar resultado (texto/CSV).
4. Se **42P01**: objeto ausente — registrar na matriz (não é falha do script).
5. Se **42501**: marcar linha como **NÃO VERIFICADO** (permissão).
6. **Não** executar bloco 09-D comentado até 09-B = true.
7. **Nunca** chamar `resolve_coach_context(...)` no Editor (proibido nesta fase).

### 3.2 Resumo dos blocos

| # | Objetivo | Resultado esperado **pré-054** |
|---|----------|--------------------------------|
| 01 | Versão PG / role sessão | Qualquer versão Supabase suportada |
| 02 | Tabelas existem? | Variável; MT legado costuma existir em prod antiga |
| 03 | Colunas | Todas as listadas em §2.1; `seat_role` pode faltar (aviso) |
| 04 | FK/CHECK | FK memberships → companies; link → subscription |
| 05 | Índices | Opcional |
| 06 | Função 054 | `function_exists = false` |
| 07 | Grants função | Vazio pré-deploy |
| 08 | RLS / grants tabela | Links sem SELECT authenticated (pós-015) |
| 09 | Histórico migrations | Frequentemente **inconclusivo** |
| 10 | Matriz estrutural | Preferir 0× `COLUMN_MISSING` crítico |

**Quantidade:** **10 consultas principais** (várias com sub-SELECTs no mesmo bloco).

---

## 4. Matriz de compatibilidade (evidência Hosted — execução manual 2025-12-15)

| Item | Esperado pela 054 | Resultado Hosted | Situação |
|------|-------------------|------------------|----------|
| `company_licenses` | `user_id`, `company_id`, `status`, `seat_role` | Todas presentes; `seat_role` nullable, default `'student'` | **COMPROVADO NO HOSTED** |
| `company_memberships` | `user_id`, `company_id`, `role`, `status` | Todas presentes (+ `consumes_seat`) | **COMPROVADO NO HOSTED** |
| `student_academy_links` | `student_user_id`, `academy_subscription_id`, `status` | Presentes; `status` nullable (drift vs 012b) | **COMPROVADO NO HOSTED** |
| `academy_subscriptions` | `id`, `status` | Presentes; schema alinhado 012b | **COMPROVADO NO HOSTED** |
| `companies` | FK memberships | Existe; FK `company_memberships` → `companies` | **COMPROVADO NO HOSTED** |
| `resolve_coach_context` | **Ausente** pré-deploy | `function_exists: false`; 09-E confirma | **COMPROVADO NO HOSTED** |
| SECURITY DEFINER | `true` pós-deploy | Só validável **após** apply (consulta 06) | **NÃO VERIFICADO** (pré-deploy) |
| Owner / `search_path` | postgres + `pg_catalog, public` | Só validável **após** apply | **NÃO VERIFICADO** (pré-deploy) |
| Grants EXECUTE | `authenticated` sim; anon/PUBLIC não | `null` pré-função (consulta 07) | **NÃO VERIFICADO** (pré-deploy; esperado) |
| RLS / privilégios 015 | `student_academy_links` sem SELECT em `authenticated` | Grants: **sem** `SELECT` para `authenticated`/`anon` em links | **COMPROVADO NO HOSTED** |
| Índices legado | partial unique `active` / aluno | `idx_student_academy_one_active` presente | **COMPROVADO NO HOSTED** |
| Funções âncora | MT + legado + BYOK | `get_user_company_links`, `get_student_academy_access`, `get_ai_credential_status` = true | **COMPROVADO NO HOSTED** |

**Classificação:** **COMPATÍVEL** para apply da migration 054 (estrutura). Pós-deploy: reexecutar **06, 07** e smoke JWT.

### 4.1 Lacunas na evidência enviada

| Consulta | Gap | Impacto |
|----------|-----|---------|
| 04 (CHECK / FK legado) | Colado só FK de `company_*`; **sem** linha `student_academy_links` → `academy_subscriptions` | Baixo se índice e colunas existem; recomenda-se confirmar FK no Editor |
| 08 (RLS flags / policies) | Não colado `rls_enabled` / `pg_policies` | Médio para auditoria geral; **054** não depende de RLS do caller |
| 10 (contagem `COLUMN_MISSING`) | Só trecho `seat_role COLUMN_OK` | Coberto pela consulta 03 (13/13 colunas críticas) |

### 4.2 Drifts observados (não bloqueiam 054)

| Drift | Nota |
|-------|------|
| `student_academy_links.status` nullable no Hosted | 054 filtra `status = 'active'`; linhas NULL não entram |
| `company_licenses.seat_role` nullable | Compatível com lógica 054 (`NULL` = aluno) |
| `authenticated` com DML em `company_licenses` / `academy_subscriptions` | Diverge do endurecimento **023** — **débito de segurança** separado; não impede DEFINER |
| PG **17** (`server_version_num` 170012) | Compatível com plpgsql da 054 |

### 4.3 Decisão B2C neste Hosted

Com **todas** as tabelas legado presentes, `student_b2c` só aplica a utilizadores **sem** licença MT ativa **e** sem link legado `active` com assinatura `active` — comportamento **esperado**, não mascaramento por tabela ausente.

**Recomendação arquitetural:** manter **Alternativa A** (regra R4 atual) + checklist operacional **C** antes do apply (backup/janela) — ver §5.5 do documento original.

---

## 5. Análise do fallback `student_b2c`

### 5.1 Comportamento atual da 054 (`student_self`, sem hint)

Ordem resumida:

1. Licenças MT ativas (`seat_role` NULL/`student`) → `student_company` (D1: **1 licença**).
2. Senão, se existir `student_academy_links` → legado com assinatura **active** (R4).
3. Senão → **`student_b2c`** (`link_source: none`).

Tabela ausente (`to_regclass` false) ⇒ ramo legado **pulado** ⇒ pode cair em **B2C** sem erro.

### 5.2 O que é um aluno B2C legítimo hoje?

| Camada | Critério |
|--------|----------|
| UX piloto `getAICoachTip` | `isEligibleStudentForIndividualAi(user)` — `tenantRole === 'student'` ou `gymRole === 'student'`, sem papéis bloqueados |
| Billing / assinatura | `users` + assinaturas/recargas (fora da 054) |
| 054 | **Ausência** de vínculo MT ou legado comprovado — **não** lê `plan_type` nem `user_subscriptions` |

Não há, na 054, fonte independente de “é assinante B2C pago” — apenas “sem vínculo empresa/academia detectável no Postgres”.

### 5.3 Perguntas de arquitetura

| # | Resposta curta |
|---|----------------|
| Fonte confiável B2C? | Perfil cliente + BYOK gate **050**; **não** a RPC sozinha |
| Tabela ausente mascara B2B incompleto? | **Sim** — aluno só legado aparece como B2C no Coach |
| Distinguir ausência legítima vs falha? | **Catálogo** (consultas 02/10) + funções âncora (`get_student_academy_access`) — não pelo JSON da RPC |
| Contexto incorreto possível? | **Semanticamente** (prompt); **não** cross-tenant de dados (sem company_id) |
| Compatibilidade legítimos B2C? | **Mantida** — regra atual é o default histórico do piloto |

### 5.4 Impacto no system prompt

`AIContextBuilder.scopeInstructionFor`:

- `student_b2c`: *"treino pessoal (B2C). Não assuma dados de academias..."*
- `student_company` / `legacy_b2b_academy`: instruções com tenant/assinatura

Classificação errada **não** libera `companyId` no scope para `student_personal` kinds, mas **muda tom** do modelo.

### 5.5 Alternativas arquiteturais (sem mudança nesta fase)

#### Alternativa A — Manter regra R4 atual (recomendada para **apply mínimo**)

| Dimensão | Avaliação |
|----------|-----------|
| Segurança | **Fail-closed** em legado quando tabelas existem; sem vazamento cross-tenant |
| Compatibilidade | Alinhada a R1/R4 e testes 25/25 |
| Usuários existentes | B2C reais e “sem vínculo detectável” iguais |
| Gateway | `getAICoachTip` continua `student_self` |
| BYOK | Inalterado (`invokeAiWithPolicy` após contexto) |
| Migration | Só **054** |
| Regressão | Baixa se schema Hosted completo |

**Risco:** B2B legado sem tabela ⇒ Coach trata como B2C.

#### Alternativa B — Fail-closed estrutural (nova migration futura)

Se `student_academy_links` **deveria** existir (âncora `get_student_academy_access` presente) mas `to_regclass` false, ou padrão “só legado” detectado em metadados: retornar `LEGACY_INFRASTRUCTURE_UNAVAILABLE` em vez de B2C.

| Dimensão | Avaliação |
|----------|-----------|
| Segurança | Mais explícita em ops |
| Compatibilidade | Quebra B2C para bases “meio migradas” |
| Gateway | Mais `CoachContextError` → fallback estático no tip |
| BYOK | Sem mudança |
| Migration | **055+** alteração 054 |
| Regressão | Média — exige definição de “deveria existir” |

#### Alternativa C — Sinal operacional pré-deploy (sem SQL)

Bloquear apply 054 enquanto CONSULTA 02 mostrar legado ausente **e** produto ainda depende de `get_student_academy_access` / alunos sem `company_licenses`.

| Dimensão | Avaliação |
|----------|-----------|
| Segurança | Processo |
| Compatibilidade | Preserva regra SQL |
| Usuários | Evita subdeclaração mascarada |
| Gateway | Só após checklist verde |
| BYOK | Ortogonal |
| Migration | Nenhuma |
| Regressão | Baixa |

**Recomendação para decisão humana:** adotar **C** antes do primeiro apply; manter **A** no código até evidência Hosted; considerar **B** só se relatórios mostrarem legado ativo sem tabela.

---

## 6. Impacto no `getAICoachTip`

### 6.1 Fluxo

```
HomePage → getAICoachTip(user)
  → (offline / !isEligibleStudentForIndividualAi) → string estática
  → completeAI({ providerId: gemini_byok, scope: { kind: 'student_personal' }, feature: coach_tip })
    → GeminiBYOKProvider.complete
      → coachContextHintsFromScope → { intent: 'student_self' }
      → resolveAIContextAuthorized
        → resolveCoachContext → supabase.rpc('resolve_coach_context')
        → scopeInstruction + resolveAIContextAuthorized scope
      → invokeAiWithPolicy (BYOK, consent 050, rate 031…)
```

### 6.2 Quando a RPC é obrigatória

Sempre que o piloto passa os gates iniciais e chama `completeAI` com `gemini_byok` — **antes** de qualquer chamada Gemini.

### 6.3 RPC ausente no Hosted (hoje)

| Etapa | Comportamento |
|-------|----------------|
| PostgREST | Erro RPC |
| `resolveCoachContextService` | `CoachContextError` `COACH_CONTEXT_RPC_UNAVAILABLE` |
| `getAICoachTip` | **Não** trata `CoachContextError` explicitamente; cai no `catch` genérico → **dica estática** (igual policy BYOK offline-like) |

Usuário **não** vê mensagem “RPC ausente”; vê motivação genérica.

### 6.4 Após apply 054

| Cenário RPC | UX `getAICoachTip` |
|-------------|-------------------|
| `ok` + contexto | Dica personalizada BYOK |
| `AMBIGUOUS_*`, `LICENSE_NOT_FOUND`, legado inactive | `CoachContextError` → fallback estático |
| `COACH_CONTEXT_RPC_UNAVAILABLE` | Fallback estático |
| BYOK não configurado | Mensagem configurar chave |
| `StudentAiPolicyError` | Fallback estático |

### 6.5 Usuários legítimos perdem recurso?

| Caso | Risco |
|------|-------|
| B2C com BYOK, sem vínculos | **Ganham** IA após 054 |
| 1 licença MT | Passam a `student_company` (D1) — **comportamento desejado** |
| Multi-vínculo sem hint | **Negado** (`AMBIGUOUS_COMPANY`) — fallback estático |
| Legado só B2B, tabela OK | `legacy_b2b_academy` |
| Legado esperado mas tabela ausente | **B2C** no modelo — possível tom errado, BYOK ainda funciona |

### 6.6 Uso de `student_b2c` no modelo

`scopeInstruction` reforça B2C; `resolvedCoachContextToAIContextScope` mapeia para `{ kind: 'student_personal' }` — **não** envia `companyId` ao Gemini.

---

## 7. Riscos identificados

| ID | Risco | Mitigação |
|----|-------|-----------|
| R1 | Drift colunas Hosted | CONSULTA 10 antes do apply |
| R2 | `student_b2c` mascarando legado | Decisão §5.5 C ou apply 012b–015 antes |
| R3 | Multi-academia no piloto | Produto: hint futuro ou aceitar AMBIGUOUS |
| R4 | RPC ausente silenciosa para usuário | Comunicar deploy; monitorar logs `resolve_coach_context RPC falhou` |
| R5 | Prod único sem staging | Backup + janela (5.6.1) |
| R6 | `schema_migrations` ausente | Não inferir; usar catálogo 02–10 |

---

## 8. Pendências de decisão humana

1. Resultados das consultas 01–10 → atualizar matriz §4.  
2. Aceitar **Alternativa A + C** ou exigir **B** antes de produção legado.  
3. Comunicar mudança D1 (1 licença → contexto empresa) no tip da Home.  
4. Autorizar apply **054** (fora desta fase).  
5. **Autorização para editar** `MIGRATIONS_BILLING_ORDER.md` (proposta abaixo).

---

## 9. Ordem de migrations — proposta (NÃO aplicada nesta fase)

Incluir após a linha 46 (`053_user_insert_onde2_hosted_align.sql`):

| Ordem | Arquivo | Função |
|-------|---------|--------|
| 47 | `054_resolve_coach_context.sql` | **IA-A.5.5** — RPC `resolve_coach_context`; Coach Virtual / Gateway; **após 023 e 040**; legado **012b–015** opcional mas recomendado se B2B academia ativo; **não** misturar na mesma janela que BYOK sem runbook |

**Solicitação:** confirmar se o responsável autoriza **commit** dessa linha em `MIGRATIONS_BILLING_ORDER.md` em fase posterior.

---

## 10. Próximas etapas

1. ~~Executar consultas 01–10~~ **Concluído** (evidência §4).  
2. **Decisão humana:** autorizar janela + backup (`FASE_IA_A5_6_1` checklist A).  
3. **Apply:** `054_resolve_coach_context.sql` integral no SQL Editor (um arquivo).  
4. **Pós-apply:** consultas **06–07**; confirmar `prosecdef`, `search_path`, `GRANT EXECUTE` só `authenticated`.  
5. **Smoke:** conta piloto `getAICoachTip` (BYOK configurado).  
6. **Não** iniciar IA-A.5.7 / `ChatbotPopup` no Gateway até fase dedicada.

---

## 10.1 Registro das consultas (resumo executivo Hosted)

| # | Resultado chave |
|---|-----------------|
| 01 | `postgres` / PG 17.12 |
| 02 | 5/5 tabelas `existe: true` |
| 03 | Colunas críticas 054 presentes |
| 04 | FK `company_licenses` / `company_memberships` → `companies`, `users` |
| 05 | Índices `user_id`, `company_id`, `student_user_id`, partial unique active |
| 06 | `function_exists: false` |
| 07 | `can_execute: null` (função ausente) |
| 08 | Links: authenticated **sem SELECT**; licenses: authenticated **com SELECT** |
| 09 | `supabase_migrations` **ausente**; âncoras MT/legado/BYOK presentes |
| 10 | `seat_role` → `COLUMN_OK` |

---

## 11. Arquivos inspecionados (Cursor)

- `supabase/migrations/054_resolve_coach_context.sql`
- `012b_academy_tables_baseline.sql`, `013_academy_activation_security.sql`, `014_academy_activation_code_protection.sql`, `015_academy_links_select_privilege_hardening.sql`
- `023_join_code_seat_role.sql`, `040_company_memberships_baseline.sql`, `049_redeem_apply_plan_type_safe.sql`
- `docs/MIGRATIONS_BILLING_ORDER.md`
- `docs/audits/FASE_IA_A5_5_R4_REVISAO_CORRETIVA_SEGURANCA.md`, `FASE_IA_A5_6_AUDITORIA_INTEGRACAO_COACH_VIRTUAL.md`, `FASE_IA_A5_6_1_PRE_VALIDACAO_IMPLANTACAO_RPC_054.md`
- `services/geminiService.ts`, `services/ai/context/AIContextBuilder.ts`, `services/ai/context/coachContextHints.ts`, `services/ai/providers/GeminiBYOKProvider.ts`, `services/coach/resolveCoachContextService.ts`, `services/studentAiProfile.ts`
- `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`, `FASE_024_10_2_HOSTED_READ_ONLY.sql` (padrões READ-ONLY)

## 12. Arquivos criados

1. `docs/audits/FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`
2. `docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md` (este)

---

## Confirmações

- [x] Nenhum código de implementação alterado.  
- [x] Migration 054 não alterada.  
- [x] Nenhuma consulta remota executada pelo Cursor.  
- [x] Migration 054 **não** aplicada; IA-A.5.7 **não** iniciada.

---

*Evidência Hosted incorporada em 2025-12-15. Apply 054 aguarda autorização operacional explícita.*