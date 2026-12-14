# FASE IA-A.6 — Runbook: apply pacote BYOK no Supabase Hosted

**Autorização:** explícita do responsável (2025-12-13).  
**Projeto:** `dbugchiwqwnrnnnsszel` (produção única).  
**Baseline pré-apply:** `docs/audits/FASE_IA_A5_2_RECONCILIACAO_HOSTED_BYOK.md` (pacote BYOK **ausente**).

**Escopo desta fase:** aplicar migrations **030 → 031 → 050 → 051 → 052**, configurar secret Edge, publicar **ai-byok-credential** e **ai-proxy**, validar com R0-B.

**Fora do escopo (não misturar na mesma janela sem decisão separada):** `053_user_insert_onde2_hosted_align.sql`, hotfixes join code, billing legado.

---

## 0. Pré-requisitos confirmados (IA-A.5)

| Item | Estado esperado |
|------|-----------------|
| `auth.users` | Existe (Supabase padrão) |
| `public.users` | Existe |
| `public.platform_admin_roles` | **Presente** (R15) |
| Pacote BYOK | **Ausente** (será criado) |

---

## 1. Antes de executar (obrigatório)

1. **Backup:** snapshot / backup lógico pelo painel Supabase ou `pg_dump` do schema `public` (e documentar horário).
2. **Janela:** avisar que IA BYOK ficará indisponível até o fim do deploy.
3. **Chave de criptografia BYOK (nova):** gerar **offline**, **não** commitar.

   **PowerShell (32 bytes → base64):**

   ```powershell
   [Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }) -as [byte[]])
   ```

   Guardar em gerenciador de senhas. Se perder, credenciais BYOK existentes **não** descriptografam.

4. **Confirmar projeto no Dashboard:** ref `dbugchiwqwnrnnnsszel`.

---

## 2. Apply SQL — ordem e arquivos

Executar no **SQL Editor**, **um arquivo por execução**, na ordem abaixo.  
Copiar o conteúdo **integral** de cada migration do repositório.

| Ordem | Arquivo | Caminho |
|-------|---------|---------|
| 1 | 030 | `supabase/migrations/030_user_ai_credentials_byok.sql` |
| 2 | 031 | `supabase/migrations/031_ai_proxy_rate_limiting.sql` |
| 3 | 050 | `supabase/migrations/050_student_ai_individual_consent.sql` |
| 4 | 051 | `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql` |
| 5 | 052 | `supabase/migrations/052_ia_a28_owner_teardown_consent_optout.sql` |

### Por migration

**Após cada passo:**

- Anotar: `Success` ou erro completo (sem secrets).
- Se **erro**: **parar**; não aplicar as seguintes até corrigir (rollback §7).

**030:** cria `user_ai_credentials`, RPC `get_ai_credential_status`.

**031:** `ai_proxy_rate_buckets`, `ai_proxy_inflight`, `ai_proxy_rate_limit_consume` / `release`.

**050:** consentimento, `assert_student_ai_individual_access`, gates — depende de **017** (`platform_admin_roles`) ✓.

**051:** BYOK rate sem inflight leak; `assert_student_ai_individual_profile_only`; hardening gate.

**052:** `set_student_ai_individual_consent` — opt-out titular sem gate de aluno.

---

## 3. Validação SQL pós-apply (READ-ONLY)

Rodar no SQL Editor (pacote existente):

1. **R0-B** — esperar **14 linhas** com `existe_no_catalogo: true`.
2. **R0-C** — `tem_030_tabela`, `tem_050_assert`, `tem_consent_set` → **true**.
3. **R06/R07** (opcional) — `authenticated` **sem** privilégio em `user_ai_credentials`.
4. **R10** — `authenticated` EXECUTE nas RPCs de titular; **sem** EXECUTE público em `_student_ai_individual_profile_gate`.

Arquivo: `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql` (blocos correspondentes).

Classificar R0-B: **PRESENTE_NOMINALMENTE** → após R02/R10, marcar **validado** ou **PRESENTE_MAS_NAO_VALIDADA** se drift.

---

## 4. Secrets e Edge Functions

### 4.1 Secret (painel Supabase)

**Project Settings → Edge Functions → Secrets** (ou CLI):

| Nome | Valor |
|------|--------|
| `AI_CREDENTIALS_ENCRYPTION_KEY` | base64, **32 bytes** decodificados (gerado §1) |
| `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | `1` (opcional) |

**Não** reutilizar chave de outro ambiente. **Não** colar o valor em chat/issue.

As Edges já usam `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` do ambiente Supabase quando deployadas pelo CLI vinculado.

### 4.2 Deploy (máquina com Supabase CLI logada)

Na raiz do repo:

```bash
supabase link --project-ref dbugchiwqwnrnnnsszel
supabase secrets set AI_CREDENTIALS_ENCRYPTION_KEY="<base64-32-bytes>" --project-ref dbugchiwqwnrnnnsszel
supabase functions deploy ai-byok-credential --project-ref dbugchiwqwnrnnnsszel
supabase functions deploy ai-proxy --project-ref dbugchiwqwnrnnnsszel
```

(Alternativa: deploy pelo Dashboard upload — preferir CLI para paridade com o repo.)

### 4.3 Smoke test funcional (conta de teste)

1. Login como **aluno elegível** (formal B2B hoje; B2C amplo é fase app posterior).
2. **Minha IA** → aceitar termos → `set_student_ai_individual_consent` (Network: 200, não 404).
3. Cadastrar chave Gemini de **teste** (conta Google do titular) via `ai-byok-credential` — resposta sem vazar chave.
4. Uma mensagem de coach/chat que use `invokeAiWithPolicy` — proxy 200 ou erro Gemini explícito, **não** 404 RPC.

**Não** usar chave de produção de terceiros em ticket.

---

## 5. Comportamento esperado se algo falhar

| Sintoma | Causa provável |
|---------|----------------|
| RPC 404 `assert_student_ai_individual_access` | Migration 050+ não aplicada |
| Edge 500 `encryption_not_configured` | Secret ausente ou base64 inválido |
| 403 `STUDENT_PROFILE_REQUIRED` | Perfil não é aluno formal (gate 050/051) — esperado até IA-A.8 |
| Chat bloqueia antes do proxy | Legado `verificar_limite_antes_uso` / `usageLimitService` no app — fase desacoplamento |

---

## 6. O que **não** muda nesta fase

- Elegibilidade B2C BYOK no SQL (decisão IA-A.4.2) — ainda gate `gym_role`/`tenant_role` student.
- Remoção de legado comercial no `ChatbotPopup`.
- Ollama / política local independente.

---

## 7. Rollback (se apply falhar no meio)

1. **Preferencial:** restaurar backup pré-janela (§1).
2. **Sem backup:** não dropar tabelas à mão em produção sem plano SQL reverso revisado; abrir incidente e restaurar snapshot se existir.

Objetos criados pelo pacote: `user_ai_credentials`, `student_ai_individual_consent(_events)`, `ai_proxy_rate_buckets`, `ai_proxy_inflight`, funções listadas em R0-B.

---

## 8. Encerramento IA-A.6

Marcar concluído quando:

- [x] Migrations 030 → 052 aplicadas sem erro (2025-12-14)  
- [x] R0-B: 14/14 presentes (2025-12-14)  
- [x] Secret configurado (confirmar presença **sem** valor)  
- [x] Edges deployadas (Dashboard lista `ai-proxy`, `ai-byok-credential`)  
- [ ] Smoke test mínimo documentado  
- [x] **FASE_IA_A6_EVIDENCIA_APPLY.md** com resultados sanitizados  

---

## 9. Referências

- Ordem geral migrations: `docs/MIGRATIONS_BILLING_ORDER.md` (linhas 030–052)
- Coleta READ-ONLY: `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql`
- Reconciliação pré-apply: `docs/audits/FASE_IA_A5_2_RECONCILIACAO_HOSTED_BYOK.md`