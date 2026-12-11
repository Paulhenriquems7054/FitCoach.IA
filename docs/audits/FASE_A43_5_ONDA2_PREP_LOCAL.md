# FASE A43.5 — Preparação local Onda 2 (INSERT `public.users`)

**GO:** preparação local (sem apply Hosted nesta entrega)  
**Pré-requisito Hosted:** Onda 1 concluída — `FASE_A43_4_ONDA1_REVOKE_EVIDENCIA_HOSTED.md`

---

## Artefatos

| Arquivo | Função |
|---------|--------|
| `supabase/migrations/053_user_insert_onde2_hosted_align.sql` | Migration canônica |
| `docs/sql/FASE_A43_5_ONDA2_APPLY_HOSTED.sql` | Roteiro PRE/POST + referência apply |
| `services/supabaseService.ts` | `authService.signUp` sem INSERT cliente |

---

## O que a 053 faz

1. Cria `assert_users_self_service_insert` — **`active`/`inactive` apenas** (sem `trial`).
2. Atualiza `handle_new_user` com GUC `auth_profile_provision`.
3. Reaplica `protect_users_billing_columns` (corpo **046** + INSERT).
4. Recria gatilho **`BEFORE INSERT OR UPDATE`**.
5. Policy INSERT `authenticated` + `auth.uid() = id`.

---

## Apply Hosted (quando autorizar)

1. Backup / ponto de rollback documentado.  
2. Executar **053** completo no SQL Editor (mesmo projeto `dbugchiwqwnrnnnsszel`).  
3. Blocos **OND A2-POST** em `FASE_A43_5_ONDA2_APPLY_HOSTED.sql`.  
4. Smoke: cadastro e-mail teste; tentativa INSERT malicioso deve falhar no trigger.

---

## Fora deste pacote (ainda pendente)

| Item | Nota |
|------|------|
| `025b` `link_staff_company_membership` | **Ausente** no Hosted — convite staff |
| REVOKE grants coluna/tabela | Fase posterior pós INSERT endurecido |
| CHECK comercial `trial` em `subscription_status` | Não alterado; trial em `ai_subscription_status` / `expiry_date` |

---

## App

`LoginPage` já usa trigger; `authService.signUp` deixa de duplicar INSERT (aguarda perfil via trigger + retry).