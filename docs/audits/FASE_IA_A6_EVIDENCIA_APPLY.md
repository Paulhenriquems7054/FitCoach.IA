# FASE IA-A.6 — Evidência pós-apply BYOK (Hosted)

**Projeto:** `dbugchiwqwnrnnnsszel`  
**Data apply (operador):** 2025-12-14  
**Autorização:** IA-A.6 explícita.

---

## 1. Ações executadas

| Ação | Resultado |
|------|-----------|
| Backup Hosted | Concluído (operador) |
| SQL `030_user_ai_credentials_byok.sql` | Success |
| SQL `031_ai_proxy_rate_limiting.sql` | Success |
| SQL `050_student_ai_individual_consent.sql` | Success |
| SQL `051_ia_a26_byok_rate_profile_gate_fix.sql` | Success |
| SQL `052_ia_a28_owner_teardown_consent_optout.sql` | Success |
| Secret `AI_CREDENTIALS_ENCRYPTION_KEY` | Configurado no painel (valor não documentado) |
| `supabase functions deploy ai-byok-credential` | Deployed |
| `supabase functions deploy ai-proxy` | Deployed |
| CLI login + `supabase link` | OK (2025-12-14) |

---

## 2. Validação READ-ONLY pós-apply

### R0-B (inventário nominal)

**14/14** objetos com `existe_no_catalogo: true`:

- Tabelas: `user_ai_credentials`, `ai_proxy_rate_buckets`, `ai_proxy_inflight`, `student_ai_individual_consent`, `student_ai_individual_consent_events`
- Funções: `get_ai_credential_status`, `ai_proxy_rate_limit_release`, `ai_proxy_rate_limit_consume`, `_ai_proxy_rate_limit_for_operation`, `assert_student_ai_individual_access`, `get_student_ai_individual_consent_status`, `_student_ai_individual_profile_gate`, `set_student_ai_individual_consent`, `assert_student_ai_individual_profile_only`

Classificação: **PRESENTE_NOMINALMENTE** (estrutura/ACL/corpo: validação opcional R06–R10 + R13-B local).

### R0-C

| Flag | Valor |
|------|-------|
| `tem_030_tabela` | true |
| `tem_050_assert` | true |
| `tem_consent_set` | true |

---

## 3. Veredito IA-A.6 (infra)

| Critério | Resultado |
|----------|-----------|
| GO infra Postgres BYOK | **Sim** |
| GO Edge BYOK (deploy) | **Sim** |
| GO piloto usuários / produção BYOK | **Pendente** — smoke app + elegibilidade B2C + legado chat |
| GO segurança completa | **Pendente** — leitura conjunta R05–R10 (opcional pós-apply) |

---

## 4. Pendências pós-IA-A.6

1. Smoke funcional: Minha IA → consent → chave → mensagem IA (aluno formal).
2. IA-A.8: elegibilidade aluno B2C no gate SQL/TS.
3. IA-A.9: desacoplamento `ChatbotPopup` / cotas legadas.
4. Rotação de `AI_CREDENTIALS_ENCRYPTION_KEY` se chave foi exposta em canal não privado.

---

## 5. Referências

- Pré-apply: `FASE_IA_A5_2_RECONCILIACAO_HOSTED_BYOK.md`
- Runbook: `FASE_IA_A6_RUNBOOK_APPLY_BYOK_HOSTED.md`
- Coleta SQL: `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql`