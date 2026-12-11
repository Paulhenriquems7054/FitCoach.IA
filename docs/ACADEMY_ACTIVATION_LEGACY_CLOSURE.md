# Fechamento — ativação legada de academias (013)

Relatório técnico local. Nenhuma migration aplicada no Hosted conforme instruções do projeto.

## A. Diagnóstico original (`activationCodeService`)

**Antes da correção**, o serviço executava no navegador (JWT `authenticated`):

1. `SELECT` em `academy_subscriptions` por `activation_code` (expunha metadados e permitia enumeração).
2. `INSERT` em `student_academy_links` com policy legada *"Users can create own academy links"* (`migration_criar_sistema_ativacao_academias.sql`).
3. `UPDATE` em `academy_subscriptions.licenses_used` sem lock transacional consistente.

**Riscos:** concessão de vínculo/benefício sem validação atômica no servidor, corrida entre ativações, possível esgotar licenças incorretamente, leitura cross-tenant de linhas de assinatura se RLS em `academy_subscriptions` estivesse ausente ou fraca no Hosted.

**Chamadores:** `pages/ActivationScreen.tsx`, `services/supabaseService.ts` (signup com cupom/código), leitura de acesso em `services/subscriptionService.ts`.

**Edge Functions:** criação de `academy_subscriptions` via webhook de pagamento (fora do fluxo de resgate pelo aluno).

## B. Fluxo antes e depois

| Etapa | Antes | Depois (código + 013) |
|-------|--------|------------------------|
| Validação | Cliente lê `academy_subscriptions` | RPC `preview_academy_activation_code` (SECURITY DEFINER) |
| Identificação academia | No cliente | Dentro da RPC |
| Licenças | Cliente compara campos | RPC `redeem` com `FOR UPDATE` |
| Vínculo aluno | `INSERT` pelo cliente | `INSERT` só dentro da RPC |
| `licenses_used` | `UPDATE` pelo cliente | `UPDATE` só dentro da RPC |
| Titularidade | Parcial (RLS INSERT) | `auth.uid()` na RPC + checagem `userId` no TS |
| `users.plan_type` | Não alterado | Inalterado (regra comercial preservada) |

## C. RLS e permissões (`academy_subscriptions` / `student_academy_links`)

**Estado legado documentado no repositório** (`migration_criar_sistema_ativacao_academias.sql`):

- `student_academy_links`: SELECT próprio; INSERT próprio; ALL para `service_role`.
- `academy_subscriptions`: sem políticas RLS explícitas neste arquivo (risco no Hosted se RLS não estiver habilitada).

**Migration 013 (proposta):**

- `academy_subscriptions`: RLS habilitada; **apenas SELECT** para `authenticated` quando existe `student_academy_links` ativo do próprio usuário (sem INSERT/UPDATE/DELETE para cliente).
- `student_academy_links`: remove INSERT do cliente; SELECT próprio; índice único parcial um `active` por `student_user_id`.
- RPCs: `preview_academy_activation_code`, `redeem_academy_activation_code` — `GRANT EXECUTE` só `authenticated`; `REVOKE` de `PUBLIC`.
- `check_available_licenses`: `GRANT` restrito a `service_role`.

**Cross-tenant:** resgate usa `auth.uid()`; leitura de assinatura no cliente limitada a linhas vinculadas ao aluno.

**Pendência Hosted:** políticas com outros nomes, GRANTs históricos e se RLS já está ativa em `academy_subscriptions` devem ser conferidos no staging.

## D. Arquivos modificados / criados

| Arquivo | Ação |
|---------|------|
| `supabase/migrations/013_academy_activation_security.sql` | Novo |
| `services/activationCodeService.ts` | Reescrito (só RPC) |
| `services/__tests__/activationCodeService.test.ts` | Novo |
| `tsconfig.json` | `exclude` de `exemploAtualizacaoChamadasIa.ts` |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Ordem 010→013 |
| `docs/ACTIVATION_PATHS_AUDIT.md` | Caminho academia |
| `services/exemploAtualizacaoChamadasIa.ts` | Comentário de escopo |
| `docs/ACADEMY_ACTIVATION_LEGACY_CLOSURE.md` | Este relatório |

## E. Evidência — navegador não concede benefícios diretamente

- `activationCodeService` não chama `.from('academy_subscriptions')`, `.insert`, nem `.update` — apenas `.rpc(...)`.
- 013 remove policy de INSERT em `student_academy_links` para o cliente.
- Campos de billing em `users` não são alterados no resgate academia (compatível com 012).

Com 013 **não aplicada** no Hosted, o comportamento inseguro legado **pode persistir** em produção.

## F. Testes de segurança (local)

**Jest (mocks):** `activationCodeService` — titularidade, preview esgotado, redeem OK, `already_linked`; suites billing **26 testes OK**.

**Não implementado neste repositório:** testes de integração PostgreSQL (pgTAP/SQL) para concorrência `FOR UPDATE`, RLS real e cenários cross-tenant — recomendado no staging após aplicar 013.

| Cenário | Cobertura local |
|---------|-----------------|
| Não autenticado no redeem | RPC `auth.uid()` + teste TS titularidade |
| Código inválido / esgotado | Preview + map de erros |
| INSERT assinatura pelo browser | Política 013 (validar no Hosted) |
| Dupla ativação | Índice único + exceções RPC |
| Cross-tenant SELECT assinatura | Policy SELECT vinculada |

## G. TypeScript e build

| Comando | Resultado |
|---------|-----------|
| `npm run build` (Vite) | **OK** |
| `npx jest` (suites billing + activation) | **26/26 OK** |
| `npx tsc --noEmit` | **Falha** — erros legados em todo o monorepo (~877 linhas); `exemploAtualizacaoChamadasIa.ts` **fora do escopo** via `exclude` |

**`exemploAtualizacaoChamadasIa.ts`:** pseudo-código com `...` em assinaturas inválidas para o parser TS; arquivo de documentação, sem imports em produção; correção segura = manter excluído do `tsc` ou reescrever como markdown.

**`activationCodeService.ts` no tsc:** tipos gerados do Supabase não incluem as RPCs 013 (`rpc` tipado como `never`) — corrigir em follow-up regenerando types após staging.

## H. Pendências — Supabase Hosted

1. Aplicar `010`, `011`, `012`, depois `013` na ordem documentada.
2. Confirmar existência de `academy_subscriptions` e políticas legadas reais.
3. Smoke: ativar código, `checkUserAccess` academia, preview sem vazar código de ativação em respostas indevidas.
4. Testes SQL de concorrência e RLS no staging.
5. Regenerar tipos TypeScript do Supabase.

## I. Parecer

**APROVADO COM RESSALVAS PARA AUDITORIA DE STAGING**

Ressalvas: migrations não validadas no Hosted; sem testes de integração PostgreSQL; `tsc` global ainda vermelho por débito pré-existente; `subscriptionService` depende da policy SELECT vinculada em 013 para manter acesso academia após blindagem.

**Não iniciar Fase 2.** Aguardando sua autorização para próximos passos (aplicação em staging, tipos, testes SQL).
