# FASE 045 — Relatório de implementação: cadastro de academias no Painel Master e código de vínculo automático

**Projeto:** FitCoach.IA  
**Data:** 2025-12-03  
**Escopo:** repositório local únicamente (sem Supabase Hosted)

---

## A. Resumo da implementação

Foi implementado o fluxo para o **Super Admin da plataforma** cadastrar academias pelo Painel Master (`#/platform-provision-company`), com geração **automática**, **determinística** e **única** do `companies.join_code` a partir do nome da academia. A solução reutiliza o mecanismo oficial de adesão (`preview_company_join_code`, `redeem_company_join_code`, `joinCodeService`, `#/academy-join`).

A migration **`026_platform_provision_company_join_slug.sql`** concentra as mudanças de banco (normalização, alocação com colisão, RPC de provisionamento e rotação Super Admin, validação de comprimento 6–32). **Não foi aplicada no Hosted.**

---

## B. Arquivos criados

| Arquivo | Função |
|---------|--------|
| `supabase/migrations/026_platform_provision_company_join_slug.sql` | SQL: normalização, unicidade, preview/redeem, provisionamento, rotação |
| `utils/joinCodeNormalization.ts` | Normalização espelhada para prévia na UI |
| `services/platformProvisionService.ts` | Cliente RPC provisionamento / rotação |
| `pages/PlatformProvisionCompanyPage.tsx` | Formulário Painel Master |
| `services/__tests__/joinCodeNormalization.test.ts` | Testes de normalização |
| `services/__tests__/platformProvisionService.test.ts` | Testes do serviço RPC |
| `docs/audits/FASE_045_RELATORIO_IMPLEMENTACAO_CODIGO_AUTOMATICO.md` | Este relatório |

---

## C. Arquivos modificados

| Arquivo | Alteração |
|---------|-----------|
| `App.tsx` | Rota lazy `#/platform-provision-company`; liberada em `adminAllowedRoutes` / `developerAllowedRoutes` |
| `pages/AdminDashboardPage.tsx` | Card “Cadastrar academia” visível para `isPlatformSuperAdmin` |
| `components/AcademyJoinCodeAdmin.tsx` | Exibe código completo; remove rotação para admin de academia |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada da migration 026 |

---

## D. Interface de cadastro do Painel Master

- **Rota:** `#/platform-provision-company`
- **Acesso:** guard em página (`useAuthorizationFlags` → `isPlatformSuperAdmin`); backend valida `current_user_has_platform_role('platform_super_admin')`.
- **Campos:** nome, responsável, e-mail, telefone, CNPJ, plano (`subscription_plans.name`), capacidade (opcional, padrão do plano).
- **Pós-cadastro:** cartão com nome, `join_code`, plano/vagas, `master_code`, botões copiar e troca de código (Super Admin).

Atalho em **Admin Dashboard → Acesso Rápido** (somente Super Admin).

---

## E. Fluxo de provisionamento

1. Super Admin preenche o formulário e envia.
2. Frontend chama `provision_company_for_platform_super_admin` via `platformProvisionService`.
3. RPC verifica papel, e-mail duplicado, plano em `subscription_plans`.
4. `allocate_unique_join_code_from_name(v_name)` gera o código (advisory lock + sufixo numérico em colisão).
5. `INSERT` em `companies` com `join_code`, `master_code` (`generate_master_code()`), limites e status.
6. Evento em `join_code_events` (`provision_master`).
7. Resposta JSON exibida na UI.

**Idempotência parcial:** reenvio com mesmo e-mail retorna `duplicate_email` sem segundo insert.

---

## F. Estratégia de normalização

**Regras (SQL + TS):**

- Maiúsculas, remoção de acentos (mapa PT + NFD), remoção de não alfanuméricos.
- Comprimento máximo 32 no slug-base.
- Se após normalização o slug-base tiver menos de **6** caracteres, preenche com **`0`** à direita até 6 (somente na etapa de alocação no SQL; na UI a prévia usa o mesmo padding em TS).

**Nota sobre exemplos da especificação:** tabela ilustrativa citava `Academia São Lucas` → `SAOLUCAS`; a implementação usa o **nome completo normalizado** → `ACADEMIASAOLUCAS`. Não há remoção automática do prefixo “Academia”.

**Não** entram no código: CPF, CNPJ, e-mail ou username.

---

## G. Estratégia de unicidade e concorrência

- Índice existente (migration 022): unicidade em `upper(trim(join_code))`.
- `allocate_unique_join_code_from_name`:
  - `pg_advisory_xact_lock(hashtext('join_slug:' || v_base))` na transação.
  - Tenta `base`, depois `base2`, `base3`, … até limite de tentativas.
  - `unique_violation` no provisionamento → erro `unique_violation` (retry manual).

**Não** depende de checagem prévia só no frontend.

---

## H. Persistência do código

- Campo: `companies.join_code`.
- Gerado **uma vez** no provisionamento Painel Master.
- Renomear a academia **não** altera o código (nenhum trigger ligado ao `name`).

---

## I. Integração com `joinCodeService`

Sem alteração de contrato no cliente: alunos continuam em `#/academy-join` com `previewCompanyJoinCode` / `redeemCompanyJoinCode`. Após apply da 026, códigos mnemônicos passam `join_code_input_valid` (mín. **6** caracteres, substituindo regra fixa de 8 em preview/redeem).

Códigos legados `FC-…` permanecem válidos se respeitarem o novo validador de comprimento.

`utils/joinCodeUtils.isSharedJoinCode` continua identificando apenas prefixo `FC-` (redirecionamento legado em `activationCodeService`); códigos mnemônicos não são confundidos com cupom.

---

## J. Exibição no Painel Master e painel da academia

| Local | Comportamento |
|-------|----------------|
| `PlatformProvisionCompanyPage` | Código em destaque + copiar |
| `AcademyJoinCodeAdmin` | Código completo + copiar; sem botão de rotação para admin da academia |

---

## K. Tratamento de renomeação

Código **imutável** após criação. Texto explicativo no painel da academia.

---

## L. Tratamento da troca explícita

- Nova RPC: `rotate_company_join_code_platform_super_admin(company_id, confirm)`.
- Exige `platform_super_admin` e `p_confirm = true`.
- Novo código: `allocate_unique_join_code_from_name` usando o **nome atual** da empresa (mnemônico, não `FC-` aleatório).
- `rotate_company_join_code()` original **não** foi removida (Cakto / admin academia legado).

UI de troca disponível na página de provisionamento **após** cadastro (com `window.confirm`). Admin de academia **não** pode rotacionar pela UI (Fase 045).

**Pendência:** auditoria de solicitações pendentes antes de invalidar código anterior não foi modelada em tabela dedicada; risco documentado em **R**.

---

## M. Compatibilidade com webhook Cakto e demais caminhos

| Caminho | Comportamento |
|---------|----------------|
| Painel Master (novo) | `join_code` mnemônico via `allocate_unique_join_code_from_name` |
| Cakto / `generate_company_join_code()` | **Inalterado** (`FC-` aleatório) |
| Empresas já existentes | **Sem** atualização em massa de `join_code` |

---

## N. Alterações de banco necessárias (Hosted)

Dependência crítica: aplicar **`026_platform_provision_company_join_slug.sql`** após 022/017 (e cadeia documentada em `MIGRATIONS_BILLING_ORDER.md`).

Funções novas/alteradas principais:

- `join_code_input_valid`
- `normalize_company_name_join_base`
- `allocate_unique_join_code_from_name`
- `preview_company_join_code` / `redeem_company_join_code` (validação de tamanho)
- `provision_company_for_platform_super_admin`
- `rotate_company_join_code_platform_super_admin`

---

## O. Migrations criadas (sem aplicação remota)

- **`026_platform_provision_company_join_slug.sql`** — criada localmente; **não executada** no Supabase Hosted.

---

## P. Testes executados e resultados

| Comando / suíte | Resultado |
|-----------------|-----------|
| `npm run build` | **OK** |
| `joinCodeNormalization.test.ts` | **PASS** |
| `platformProvisionService.test.ts` | **PASS** |
| `joinCodeService.test.ts`, `joinCodeUtils.test.ts`, `promotionalRemoved.test.ts`, suítes billing/academia em `services/__tests__/` | **PASS** (mesma execução Jest) |
| `components/ui/*.test.tsx` | **FAIL** (ambiente `React.act` / setup legado; pré-existente) |
| `tsc --noEmit` global | **Não executado** (dívida de tipos conhecida no repo) |

---

## Q. Problemas encontrados e pendências

1. **RPC inexistente no Hosted** até apply da 026 → formulário falha com `provision_failed` no ambiente real conectado ao Hosted antigo.
2. Exemplo `SAOLUCAS` vs nome completo — decisão de produto: manter nome completo ou remover tokens comuns (“Academia”).
3. Troca de código sem checagem de convites/pendências em andamento.
4. Testes React em `components/ui` continuam quebrados (fora do escopo 045).

---

## R. Riscos conhecidos

- Concorrência extrema no mesmo slug-base: mitigada por lock + unique index; ainda possível `unique_violation` sob carga anômala.
- Rotação Super Admin invalida código antigo para **novas** adesões; vínculos existentes mantidos.
- Divergência TS/SQL na prévia: padding de `0` aplicado na UI antes do RPC; alocação no SQL repete regra — validar em staging após apply.

---

## S. Evidências de preservação comercial e multi-tenant

- Nenhum cupom/promo reintroduzido (`promotionalRemoved.test.ts` passou).
- Billing/consumo/triggers **não** alterados nesta fase.
- Autorização provisionamento só `platform_super_admin` no RPC.
- `joinCodeService` e fluxo `#/academy-join` preservados.
- Admin de academia sem permissão de rotação na UI.

---

## T. Declaração explícita — o que **não** foi executado no Hosted

- Nenhum SQL, DDL, DML ou migration aplicada no Supabase Hosted.
- Nenhum deploy de Edge Functions.
- Nenhum commit ou push.
- Nenhuma alteração em massa de `join_code` de academias existentes.

---

## Critérios de conclusão (checklist local)

| # | Critério | Status local |
|---|----------|----------------|
| 1 | Super Admin cadastra pelo Painel Master | **Sim** (UI + RPC local) |
| 2 | Código gerado pelo nome | **Sim** (migration 026) |
| 3 | Persistido em `join_code` | **Sim** (RPC) |
| 4 | Unicidade no banco | **Sim** (índice + allocate) |
| 5 | Estável após renomear | **Sim** (sem auto-update) |
| 6 | Exibido ao Super Admin | **Sim** |
| 7 | Painel academia copia/compartilha | **Sim** (`AcademyJoinCodeAdmin`) |
| 8 | Aluno usa fluxo oficial | **Sim** (sem mudança de rota) |
| 9 | Multi-tenant/autorização | **Sim** (RPC + UI guard) |
| 10 | Testes locais | **Suítes 045 OK**; UI tests legados falham |
| 11 | Dependências Hosted documentadas | **Sim** |
| 12 | Sem operações remotas não autorizadas | **Sim** |

**Aguardando avaliação do solicitante antes da Fase 046 ou apply da 026 no Hosted.**