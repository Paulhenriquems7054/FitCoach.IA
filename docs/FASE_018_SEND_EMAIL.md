# Fase 018 — Edge Function `send-email`

## Inventário de consumidores (repositório)

| Fonte | Uso |
|-------|-----|
| `docs/CODIGO_WEBHOOK_*.ts(txt)` | Exemplos legados — **não** usados pelo `cakto-webhook` atual |
| `supabase/DEPLOY_STEPS.md`, `WEBHOOK_SETUP.md` | Documentação de deploy |
| Código TypeScript de produção (`services/`, `pages/`) | **Nenhuma** invocação `supabase.functions.invoke('send-email')` |

## Conclusão

Não há consumidor legítimo no app frontend/backend TS. E-mails de confirmação de cadastro vêm do **Supabase Auth / SMTP** (ver `CORRIGIR_EMAIL_CONFIRMACAO_SUPABASE_RESEND.md`), não desta função.

**Recomendação:** descontinuar após confirmar no painel Hosted que nenhum webhook externo invoca `send-email`. Arquivo mantido com hardening para não reintroduzir spam aberto.

## Endurecimento local (018)

- CORS via `APP_URL` (`_shared/cors.ts`)
- Chamada exige **service role Bearer** ou header `x-internal-email-secret` (`SEND_EMAIL_INTERNAL_SECRET`)
- Validação básica de destinatário e tamanho de conteúdo
- Erros genéricos (sem stack/detalhes de provedor)

## Depende do painel Supabase

- `verify_jwt` na função **não** substitui a autorização acima
- Secrets: `RESEND_API_KEY`, `SENDGRID_API_KEY`, `EMAIL_FROM`, `SEND_EMAIL_INTERNAL_SECRET`
- Desabilitar JWT público anônimo se a função não for necessária
