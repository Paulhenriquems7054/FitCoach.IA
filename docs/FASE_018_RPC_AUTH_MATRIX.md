# Matriz de autorização — RPCs Fase 018

| RPC | GRANT | Identidade | Colunas / efeito | Trusted trigger |
|-----|-------|------------|------------------|-----------------|
| `academy_consume_usage(tipo, qty)` | `authenticated` | `auth.uid()` apenas | `uso_*`, `saldo_voz_extra`, `periodo_uso_mes`, demo | `usage_consume` + uid |
| `consume_b2c_voice_seconds(seconds)` | `authenticated` | `auth.uid()` | voz B2C + trial voz | `usage_consume` |
| `consume_b2c_text_message()` | `authenticated` | `auth.uid()` | `text_msg_count_today` | `usage_consume` |
| `reset_b2c_daily_counters_if_needed()` | `authenticated` | `auth.uid()` | reset diário voz/texto | `usage_consume` |
| `verificar_limite_antes_uso(user, …)` | (existente) | `p_user_id = auth.uid()` se não `service_role` | leitura + reset mensal | `usage_consume` no reset |

RPCs anteriores (010–015) inalteradas nesta matriz: `apply_paid_recharge`, ativação academia, `get_student_academy_access`, etc.

**Cliente:** UPDATE direto em colunas acima deve falhar com trigger `protect_users_billing_columns` após 016.
