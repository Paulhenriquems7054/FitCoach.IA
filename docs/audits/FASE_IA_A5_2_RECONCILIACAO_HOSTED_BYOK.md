# FASE IA-A.5.2 — Reconciliação Hosted BYOK (pós-coleta READ-ONLY)

**Projeto Supabase:** `dbugchiwqwnrnnnsszel`  
**Data da coleta (operador):** 2025-12-13 (horário local do operador)  
**Pacote SQL:** `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql` (R10 corrigido: `aclexplode` sem lista de colunas redundante)  
**Procedimento:** `docs/audits/FASE_IA_A5_PROCEDIMENTO_COLETA_HOSTED.md`

Este relatório consolida evidências coladas pelo operador após execução manual no SQL Editor. **Não** implica que o agente executou SQL no Hosted.

---

## 1. Resumo executivo

| Item | Veredito |
|------|----------|
| Pacote BYOK Postgres (migrations locais 030–031, 050–052) | **AUSENTE** no Hosted |
| Produção Gemini BYOK (infra banco + RPC) | **NO-GO** |
| `platform_admin_roles` (017) | **Presente** (`column_count`: 9) |
| PostgreSQL | **17.6** (ramo R16 PG16+) |
| Coleta READ-ONLY BYOK | **Concluída** (blocos aplicáveis) |
| Autorização para apply migrations / deploy Edge | **Não** — requer fase e aprovação explícita |

---

## 2. Evidências por bloco

### 2.1 R0 — Inventário nominal

**R0-A (parcial no paste):**

| objeto | existe |
|--------|--------|
| `public.platform_admin_roles` | **true** |

`auth.users` e `public.users`: **não constam no paste** — em projetos Supabase vigentes costumam existir; registrar localmente se ainda não anotado (`to_regclass`).

**R0-B:** os 14 objetos listados (tabelas e funções 030–052) → `existe_no_catalogo: **false**` → classificação **AUSENTE** (nominal).

**R0-C:**

| campo | valor |
|-------|-------|
| `tem_030_tabela` | false |
| `tem_050_assert` | false |
| `tem_consent_set` | false |

### 2.2 R01–R09, R11–R13, R16-B/C

Tabelas e funções BYOK: **sem linhas** — coerente com R0-B.

**R10:** sucesso, sem linhas (sem funções alvo). Primeira execução falhou por sintaxe `aclexplode` (corrigida no arquivo SQL).

**R12-A/B, R13-A/B:** vazios.

### 2.3 R15

`platform_admin_roles`: `table_exists: true`, `column_count: 9`.

### 2.4 R14 — Legado consumo / limite IA

Presente:

| proname | identity_args | security_definer |
|---------|---------------|------------------|
| `verificar_limite_antes_uso` | `p_user_id uuid, p_tipo_uso text, p_quantidade integer` | false |

Ausentes na consulta R14 (mesmos `proname` no catálogo):

- `consume_b2c_text_message`
- `consume_b2c_voice_seconds`
- `reset_b2c_daily_counters_if_needed`
- `academy_consume_usage`

**Nota:** ausência nesta consulta não prova que o app nunca chamou outros RPCs com nome/assinatura diferente; cruza com `services/usageLimitService.ts` e webhooks em fase de implementação.

### 2.5 R16 — Memberships (PG 17.6, ramo PG16+)

**R16-A1 (trecho relevante JWT):**

- `authenticator` → `anon` / `authenticated` / `service_role`: `inherit_option: false`, `set_option: true` → **APENAS_SET_ROLE_SEM_HERANCA_AUTO**.
- `postgres` → `anon` / `authenticated` / `service_role`: herança automática (admin cluster; **não** é papel JWT do cliente).

**R16-A2:** sem linhas — **esperado** no modelo Supabase (cadeia recursiva parte de `anon`/`authenticated`/`service_role` como membro com `inherit_option true`; essas roles não entram assim).

**R16-A3:** confirma vínculos SET-only `authenticator` → três roles JWT.

**Leitura:** privilégios efetivos de `authenticated`/`anon` vêm de **grants diretos** (futuro R06/R10 quando existirem objetos BYOK), não de R16-A2 vazio.

---

## 3. Reconciliação local × Hosted

| Componente | Repositório local | Hosted (evidência IA-A.5) |
|------------|-------------------|---------------------------|
| `user_ai_credentials` | migration 030 | **AUSENTE** |
| Rate limit 031 | migration 031 | **AUSENTE** |
| Consent / assert 050–052 | migrations 050–052 | **AUSENTE** |
| Edge `ai-proxy`, `ai-byok-credential` | pastas `supabase/functions/` | **Não inventariado nesta coleta** (Dashboard) |
| `platform_admin_roles` | 017 | **Presente** |
| Legado `verificar_limite_antes_uso` | 025+ | **Presente** (1 assinatura) |
| Legado `consume_b2c_*` / `academy_consume_usage` | 016/025 | **AUSENTE** (lista R14) |

---

## 4. Impacto no produto (código vs Hosted)

- Caminhos que usam `invokeAiWithPolicy` → RPC `assert_student_ai_individual_access` / consent / `user_ai_credentials` **não têm suporte no Postgres atual**.
- Legado comercial: apenas `verificar_limite_antes_uso` confirmado no catálogo; pacote de consumo B2C/academia da lista R14 **não** apareceu — divergência parcial em relação ao que o repo ainda referencia no cliente.
- Política BYOK aprovada (IA-A.4.x): irrelevante em produção até infra + desacoplamento do chat/cotas no app.

---

## 5. GO / NO-GO documental

| Critério | Resultado |
|----------|-----------|
| GO infra BYOK no Hosted | **Não** |
| GO piloto usuários reais BYOK | **Não** |
| GO continuar planejamento / fase de apply | **Sim** (humano), sem execução automática |

---

## 6. Próximo passo recomendado — FASE IA-A.6 (planejamento de apply)

**Escopo sugerido (ainda não autorizado):**

1. **Decisão de produto:** confirmar apply do pacote 030→031→050→051→052 no projeto único `dbugchiwqwnrnnnsszel` (sem staging separado, conforme decisão do projeto).
2. **Pré-apply:** backup / janela; revisar `docs/MIGRATIONS_BILLING_ORDER.md`; diff SQL no Editor (staging mental) bloco a bloco.
3. **Deploy paralelo:** secrets (`BYOK`/encryption), Edge `ai-byok-credential` + `ai-proxy`.
4. **Pós-apply:** repetir **R0-B** e blocos R01–R13; esperar `PRESENTE_NOMINALMENTE` e validação estrutural → `PRESENTE_MAS_NAO_VALIDADA` ou aceite.
5. **App (fase posterior):** elegibilidade B2C (IA-A.4.2), desacoplamento `ChatbotPopup` / `usageLimitService`, UX Minha IA, Ollama independente.

**Não iniciar apply** sem checklist escrito e autorização explícita do responsável pelo Hosted.

### Checklist mínimo antes de IA-A.6 execução

- [ ] Backup ou snapshot documentado  
- [ ] Ordem 030 → 031 → 050 → 051 → 052 validada contra dependências 017  
- [ ] Plano de rollback (restaurar backup)  
- [ ] Secrets Edge definidos no painel  
- [ ] Janela para teste com conta não produção (se existir)  
- [ ] Comunicação: BYOK indisponível até pós-apply  

---

## 7. Correções ao pacote de coleta

| Item | Ação |
|------|------|
| R10 `aclexplode` | Removida lista de colunas em `AS x` — compatível PG 17 / Supabase SQL Editor |

---

## 8. Conclusão

A coleta IA-A.5 confirma que o **pacote BYOK não está aplicado** no Supabase Hosted, alinhado a auditorias anteriores (IA-A.3.x). O banco **está pronto parcialmente** (`platform_admin_roles`). R16 reflete arquitetura Supabase padrão; **R16-A2 vazio não é achado de segurança BYOK**.

**IA-A.6 autorizada (2025-12-13).** Runbook operacional: `docs/audits/FASE_IA_A6_RUNBOOK_APPLY_BYOK_HOSTED.md` — apply manual no SQL Editor + secrets + deploy Edge pelo responsável.