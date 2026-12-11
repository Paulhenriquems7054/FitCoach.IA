# Migration 015 — Hardening de privilégios em `student_academy_links`

## Motivo

A migration 014 revogou `SELECT (activation_code)` em coluna, mas no PostgreSQL um **GRANT SELECT na tabela** (padrão Supabase em `public`) ainda permite ler todas as colunas. A 015 revoga **SELECT na tabela** para `PUBLIC`, `anon` e `authenticated`.

## SQL vs RLS

| Camada | Papel |
|--------|--------|
| **Privilégio SQL** | PostgREST recusa antes de avaliar linhas se não há `SELECT` na relação. |
| **RLS** | Filtra linhas quando o privilégio existe; policies 014 (`student_academy_links_select_own`) permanecem como defesa em profundidade. |

## Acesso do aluno

- Estado de acesso: `get_student_academy_access()` (SECURITY DEFINER).
- Ativação: `redeem_academy_activation_code(p_code)`.
- Pré-validação: `preview_academy_activation_code(p_code)` (exige `auth.uid()` desde 014).

**Sem** `GET /rest/v1/student_academy_links`.

## Privilégios esperados (pós-015)

| Papel | SELECT tabela | SELECT `activation_code` | EXECUTE RPCs aluno |
|-------|---------------|--------------------------|---------------------|
| `anon` | não | não | não |
| `authenticated` | não | não | sim (get/preview/redeem) |
| `service_role` | sim (bypass RLS) | sim | check_available_licenses |

## Testes

| Onde | O quê |
|------|--------|
| `supabase/tests/015_student_academy_links_privileges.sql` | `has_table_privilege` / `has_column_privilege` |
| Jest | Regressão TS (sem SELECT direto) |
| Staging | REST negativo + RPC positivo |

## Riscos residuais

- **Default privileges** no Hosted podem re-conceder SELECT em objetos novos — inventariar `pg_default_acl` no staging (não alterado pela 015).
- Policies órfãs no Hosted fora do repo.
- Código futuro que reintroduza `.from('student_academy_links')` no frontend falhará até usar RPC (comportamento desejado).

## Default privileges

Nenhum `ALTER DEFAULT PRIVILEGES` no repositório; impacto global **não** modificado pela 015.
