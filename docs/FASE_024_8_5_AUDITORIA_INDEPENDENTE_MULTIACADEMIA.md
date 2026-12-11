# FASE 024.8.5 — Auditoria independente READ-ONLY (multiacademia)

**Projeto:** FitCoach.IA  
**Data:** 2025-11-24  
**Auditor:** agente (repositório local, sem Hosted)  
**Base:** implementação 024.8.4 vs. achados 024.8.3  

---

## A. Resumo executivo

A Fase 024.8.4 **endereça de forma substantiva** os bloqueadores P1 documentados em 024.8.3 no **código do repositório**: `link_staff` com convite (025b), consumo de voz com `saldo_voz_extra` e lock em `company_monthly_usage`, e endurecimento parcial do app (tenant ativo, fallback IndexedDB, validação de assinatura/vínculo).

**Porém**, a auditoria independente conclui que o pacote **024 + 025 + 025b ainda não está livre de ressalvas críticas para produção**: dependência de schema `invites` **sem migration versionada**, RLS de `company_licenses` ainda **presumivelmente** atrelada a `gym_id` em artefatos legados, gaps residuais no frontend (`AdminDashboardPage`, treinadores via IndexedDB), janela TOCTOU em `verificar_limite_antes_uso`, e **nenhuma** comprovação PostgreSQL real (concorrência, RLS, apply parcial).

**Parecer:** **APROVADO COM RESSALVAS** para avançar apenas para **preparação** de validação em staging/Hosted, **não** para produção.

---

## B. Escopo e metodologia

| Item | Detalhe |
|------|---------|
| Modo | Leitura de código, migrations, docs; Jest em suítes 024.8.4 (mocks); `npm run build` não re-executado nesta fase (último build 024.8.4: PASS) |
| Não feito | SQL mutável, Hosted, Docker, Local, commit, deploy, testes de concorrência PG |
| Documentos lidos | `FASE_024_8_3`, `FASE_024_8_4`, `FASE_024_8_2`, `FASE_024_8_1`, `MIGRATIONS_BILLING_ORDER.md`, `CODIGOS_CONVITE_ACADEMIA.md` |
| Migrations localizadas | `supabase/migrations/013_academy_activation_security.sql`, `016_usage_consumption_security.sql`, `017_platform_authorization_foundation.sql`, `022_join_code_shared_adhesion.sql`, `022b_join_code_privilege_hardening.sql`, `023_join_code_seat_role.sql`, `023b_redeem_master_owner_only.sql`, `024_deprecate_rpc_013_student_adhesion.sql`, `025_multi_tenant_usage_and_platform_links.sql`, `025b_remediation_multiacademy_security.sql` |

---

## C. Auditoria de `link_staff_company_membership` (025b)

**Arquivo:** `supabase/migrations/025b_remediation_multiacademy_security.sql` (L10–106)

### C.1 Autenticação e identidade

| Verificação | Resultado |
|-------------|-----------|
| Usa `auth.uid()` | Sim (L23) |
| `user_id` do frontend na RPC | **Não** — membership sempre para `auth.uid()` |
| Destinatário nominal do convite | **Não modelado** — convite é portador do **código** (qualquer autenticado com o código aceita) |
| `acceptInvite(code, userId)` | Atualiza `users` por `userId` **parâmetro** (inviteService L265–268) enquanto membership usa `auth.uid()` — risco de inconsistência se `userId ≠ auth.uid()` (ex.: chamada incorreta) |

**Evidência invasão 024.8.3:** mitigada **após apply 025b** — não é mais possível staff sem convite `pending`. Ataque por UUID de company sozinho falha (`invite_required` / `invite_not_found`).

### C.2 Validação do convite

Validado no SQL: código (trim/upper), `pending`, expiração, `academy_id` vs `p_company_id`, papel (normalização `personal` → `personal_trainer`), bloqueio `student`.

| Campo | Fonte local |
|-------|-------------|
| Tabela `invites` | **Documentada** em `docs/CODIGOS_CONVITE_ACADEMIA.md` (L136–146): `academy_id`, `code`, `invited_role`, `status`, `expires_at` |
| Migration `CREATE TABLE invites` | **Ausente** em `supabase/migrations/` — apenas referência `public.invites%ROWTYPE` em **025b** |
| Destinatário / e-mail | **Não** consta na doc local |
| Revogação explícita | Só indireta via `status ≠ pending` |
| Enumeração de códigos | `validateInvite` faz `SELECT` por código no cliente (inviteService L95–99) — risco depende de RLS/grants em `invites` (**não auditado em PG**) |

`p_company_id` informado pelo cliente é **reconciliado** com o convite (L59–61) — não basta “chutar” company se o código for de outra academia.

### C.3 Atomicidade

- `SELECT … FROM invites … FOR UPDATE` (L42–45) serializa dois aceites do **mesmo código**.
- Membership `INSERT` + `UPDATE invites` na mesma função → **mesma transação** implícita do RPC.
- Segundo aceitador: `invite_used_or_revoked` após o primeiro marcar `accepted`.

**Ressalva (P2):** `inviteService` ainda executa `UPDATE users` **depois** do RPC. Se o RPC sucede e o `UPDATE users` falha, restam **membership + convite accepted** sem perfil alinhado (`tenant_role` / `academy_id`).

**Ressalva (P3):** cliente marca convite novamente (L285–289) — redundante e idempotente se status já `accepted`.

### C.4 Autorização e privilégios

| Item | 025b |
|------|------|
| `SECURITY DEFINER` | Sim |
| `search_path` | `pg_catalog, public` |
| GRANT `authenticated` | Sim |
| GRANT `anon` / `PUBLIC` | Revogados |
| Assinatura `(UUID, TEXT)` (025) | **DROP** em 025b (L10) |

Auto-promoção `owner`/`admin` sem convite correspondente: **bloqueada** por `invite_role_mismatch`.

`ON CONFLICT … DO UPDATE` (L82–85) pode **reativar** e **alterar role** membership existente quando novo convite válido chega — comportamento coerente com reconvite.

### C.5 Fluxos legítimos

| Cenário | Repo (pós-025b) |
|---------|------------------|
| Professor / personal com convite | OK se `invited_role` alinhado |
| Aluno como staff | Bloqueado (`use_join_code` / invite student) |
| Staff academia B via convite A | OK multiacademia (inviteService L173–182 permite staff adicional) |
| Idempotência | Convite single-use; membership upsert |

**Único caller RPC:** `services/inviteService.ts` (grep) — sem bypass direto no app.

**Risco P0 condicional:** se Hosted tiver **025 sem 025b**, a função de **2 parâmetros** do 025 continua explorável até apply 025b.

---

## D. Consumo mensal e concorrência (025 / 025b)

### D.1 Isolamento multi-tenant

**025b `academy_consume_usage`:**

- Identidade: `auth.uid()` (L123).
- `p_company_id`: licença aluno `user_has_active_student_license` (L164–166) — **não** aceita staff sem licença de aluno neste RPC.
- Limites lidos de `companies` pelo `p_company_id` (L168–175).
- Contadores em `company_monthly_usage` por `(user_id, company_id, periodo_mes)`.

**Cliente:** `academiaLimitsService.consumirUso` revalida `userHasCompanyAccess` quando há `companyId` resolvido (pós-024.8.x).

**Legado:** `gym_id` / `academias_id` não são usados no consume 025b.

**Gap (P2):** staff sem licença `student` não consome por este RPC — pode ser intencional; não há paridade documentada com consumo “ilimitado” de personal.

### D.2 Concorrência

| Mecanismo 025b | Avaliação |
|----------------|-----------|
| `uq_company_monthly_usage` UNIQUE | Evita duas linhas para o mesmo período |
| `INSERT … ON CONFLICT DO NOTHING` + `SELECT … FOR UPDATE` | Segunda sessão aguarda lock na linha criada pela primeira |
| Revalidação de limite **após** lock | Sim (texto/imagem/voz L195+) |
| `verificar_limite_antes_uso` (025, **não alterada** por 025b) | Leitura **sem** lock — TOCTOU **residual** entre verificar e consumir |

**Conclusão concorrência:** desenho em **025b consume** é **razoável** para serializar por usuário+company+mês; **não comprovado** sem teste PostgreSQL paralelo.

**Deadlock:** voz adquire lock em `company_monthly_usage` depois `users` (L181–219) — ordem consistente entre transações do mesmo tipo reduz risco; mistura com outros fluxos billing não analisada em PG.

### D.3 Limites comerciais

- Texto/imagem: teto do plano da company no mês.
- Rejeição: `LIMIT_EXCEEDED` sem UPDATE de contadores (checks antes do UPDATE).
- Rejeição em voz: lock em `users` ocorre antes da decisão; se falhar, `RETURN` sem débito de saldo (L226–230).

---

## E. Saldo extra de voz (016 / 025 / 025b)

| Pergunta | Resposta (evidência) |
|----------|----------------------|
| Fonte de verdade franquia mensal voz | `company_monthly_usage.uso_voz_minutos` (025b) |
| Fonte `saldo_voz_extra` | `users.saldo_voz_extra` (025b L216–240) |
| Ordem de consumo | Franquia company (`v_from_plan`) depois extra (`v_from_extra`) |
| Titular | `auth.uid()` no `FOR UPDATE` de `users` |
| Atômico na função consume | Sim, transação única do RPC |
| Débito duplo na mesma chamada | Não — um cálculo `v_from_plan` + `v_from_extra` |
| Saldo negativo | `GREATEST(0, …)` no UPDATE (L239) |
| Consumo de saldo de outro usuário | Não no SQL |
| B2B afetar B2C indevidamente | Extra é **global do usuário** — uso em company A debita o mesmo pool que B2C usaria; **regra comercial compartilhada** (documentada em 024.8.4) |
| B2C sem `company_id` | `academy_consume_usage` → demo ou `COMPANY_REQUIRED` (025b L150–161); B2C pleno via `consume_b2c_voice_seconds` / `consume_b2c_text_message` (`usageLimitService.ts`, 016) |
| Débito em rejeição | Não (checks antes dos UPDATEs) |

**Divergência app/SQL:** `verificar_limite_antes_uso` (025) soma `limite_voz + saldo_voz_extra` para exibir total (coerente com 025b), mas pode **mostrar** `pode_usar=true` e consume falhar sob concorrência.

**016 legacy:** `uso_voz_minutos` em `users` + `academias_id` — não espelhado pelo consume 025b (comentário 025: espelho legado removido) — **P2** para relatórios antigos.

---

## F. Auditoria do frontend (024.8.4)

### F.1 `inviteService`

| Item | Estado |
|------|--------|
| RPC com `p_invite_code` antes do `UPDATE users` | Sim (L208–236) |
| Erro se RPC falha | Sim (throw) |
| Estado parcial | **Sim** se RPC OK e `UPDATE users` falha (P2) |
| Reuso convite | RPC marca accepted; segunda tentativa falha |

Convite **não** valida `userId === auth.uid()` no TS.

### F.2 `companyStudentService` / `getAllStudents`

- Checagem staff/admin em `listCompanyStudents` (platform super admin bypass).
- `getAllStudents`: cloud vazio → `[]` **salvo** `allowLocalFallback: true`.
- **Developer / platform ops** ainda podem ativar fallback em `default-gym` (AdminDashboard / StudentManagement).

**Risco:** fallback **não é autorização**, mas ainda expõe dados locais de demo se o ambiente tiver lixo IDB (**P2** controlado).

Erro de rede → lista vazia no cloud; sem fallback padrão → **não** amplia vazamento.

### F.3 `AdminDashboardPage`

- Melhoria: `useActiveCompany` no `useEffect` principal e métricas IA parciais.
- **Pendente (P2):** trechos L549, L1844–1850 ainda usam `user.gymId` / `default-gym` e `getAllStudents` **sem** `allowLocalFallback` explícito (comportamento seguro), mas **sem** `activeCompanyId` — troca de tenant pode não refletir em importações CSV/relatórios.

### F.4 `StudentManagementPage`

- `getGymId()` + `isAuthorizedStaffAt` — alinhado.
- `allowLocalFallback` só `default-gym` + platform ops.

`getAllTrainers` / `getAllReceptionists` → **IndexedDB** sempre (**P2** isolamento).

### F.5 `subscriptionValidationMiddleware`

- Licenças ativas via `getUserCompanyLinks` antes de `gym_id`.
- `validateGymSubscriptionForCurrentUser` em `requireActiveSubscription(gymId)`.

Bypass residual: validação `gym_id` legado quando RPC links falha ou vazia (**P2**).

### F.6 `gymApiKeyService`

- `updateGymApiKey`: `isPlatformSuperAdmin` ou `isCompanyAdminFromContext` (owner/admin) — **não** confia só em `gym_id`.

Leituras/rotinas auxiliares não re-auditadas linha a linha nesta fase.

---

## G. RLS e listagem de alunos

| Objeto | Repo |
|--------|------|
| `company_monthly_usage` | RLS on; cliente sem GRANT mutate (025) |
| `company_memberships` | RLS on; `GRANT SELECT` authenticated; **sem `CREATE POLICY` nas migrations 022–025** → SELECT direto tende a **vazio** (dados via SECURITY DEFINER) |
| `company_licenses` | `GRANT SELECT` authenticated (023); políticas **legadas** em `supabase/migration_criar_companies_licenses.sql` com `users.gym_id` + `gym_role` — **não** incorporadas ao pipeline 022–025 |
| `invites` | Policies **não** encontradas em migrations |

**Distinção:**

- **No repositório:** listagem cloud depende de RLS legada `gym_id` **ou** superusuário; app adiciona gate staff em `listCompanyStudents`.
- **No Hosted:** **não verificado** — 024.8.3 L-P1-3 permanece **aberto até confirmação**.

---

## H. Compatibilidade das migrations (013 → 025b)

```
013 → 016 → 017 → 022 → 022b → 023 → 023b → 024 → 025 → 025b
```

| Ponto | Achado |
|-------|--------|
| Ordem em `MIGRATIONS_BILLING_ORDER.md` | Inclui item 19 `025b` |
| `link_staff` | 025 `(UUID,TEXT)` substituída por 025b `(UUID,TEXT,TEXT)` |
| `academy_consume_usage` | 016 `(TEXT,INT)` → 025 `(TEXT,INT,UUID)` → 025b substitui corpo |
| `verificar_limite` | 025 `(UUID,TEXT,INT,UUID)` — **inalterada** por 025b |
| DROP antigos | 025 fez `DROP verificar_limite (UUID,TEXT,INT)` e `DROP academy (TEXT,INT)` |
| Frontend | `academiaLimitsService` chama assinatura **4 parâmetros** verificar e **3** consume — compatível com 025+ |
| RPC 013 | 024 stubs `deprecated_use_join_code` no **repo**; Hosted **desconhecido** (P0 condicional 024.8.3) |

**Apply parcial:** 025 sem 025b reintroduz vetor `link_staff` e voz sem extra.

---

## I. Regressões B2B / B2C / personal

| Domínio | Preservação |
|---------|-------------|
| Join code aluno | `redeem_company_join_code` (022/023) intacto |
| Adesão 013 | Bloqueada no repo via 024; cliente `activationCodeService` testado para não chamar redeem 013 |
| Multiacademia aluno | Licenças múltiplas + `ActiveCompanyContext` (024.7/8.2) |
| Personal multi-gym | Convite staff + membership; limites IA staff não claros no consume |
| B2C | `consume_b2c_*` mantidos; demo 3 interações sem company |
| Stripe/Cakto | Sem alteração nesta onda |

---

## J. Testes e resultados

| Suíte | Execução 024.8.5 | Tipo |
|-------|------------------|------|
| `linkStaffMembershipSecurity.test.ts` | PASS | Contrato / leitura fonte |
| `studentListingSecurity.test.ts` | PASS | Mock |
| `subscriptionValidationMultiAcademy.test.ts` | PASS | Mock |
| `usageConsumptionSecurity.test.ts` | PASS (4) | Mock |
| Concorrência PG | **Não executado** | — |
| RLS Hosted | **Não executado** | — |
| `npm test` completo | Não rerun | Falha UI `React.act` pré-existente |

**Mocks não provam segurança SQL.**

---

## K. Matriz de riscos (pós-024.8.4)

| ID | P | Achado | Evidência | Exploração / impacto | Correção recomendada | PG? | Hosted? |
|----|---|--------|-----------|----------------------|----------------------|-----|---------|
| R-24.8.5-P0-1 | P0 | RPC 013 ativo no Hosted sem 024 | 024 só local | Adesão legada 013 | Apply 024 + smoke | Sim | **Sim** |
| R-24.8.5-P0-2 | P0 | 025 aplicado sem 025b | Duas assinaturas `link_staff` no histórico | Auto-membership staff | Apply 025b imediatamente após 025 | Sim | **Sim** |
| R-24.8.5-P1-1 | P1 | Tabela `invites` sem migration | Só docs + 025b `%ROWTYPE` | Apply 025b falha ou schema drift | Baseline SQL `invites` + RLS/grants | Sim | **Sim** |
| R-24.8.5-P1-2 | P1 | RLS `company_licenses` legado `gym_id` | `migration_criar_companies_licenses.sql` | Staff multi sem `gym_id` não vê alunos | Policy por `company_memberships` | Sim | **Sim** |
| R-24.8.5-P1-3 | P1 | Convite portador (sem destinatário) | RPC + doc | Vazamento de código → takeover staff | Opcional: `invited_user_id` / e-mail | Médio | Médio |
| R-24.8.5-P2-1 | P2 | TOCTOU `verificar_limite` | 025 inalterado | UI optimista; consume nega | Unificar checagem no consume ou lock leitura | Sim | Opcional |
| R-24.8.5-P2-2 | P2 | Estado parcial invite | inviteService ordem RPC→users | Membership sem perfil | Transação única ou rollback compensação | Opcional | — |
| R-24.8.5-P2-3 | P2 | AdminDashboard trechos `gymId` | L549, L1844+ | Métricas/import fora do tenant ativo | Uniformizar `activeCompanyId` | — | — |
| R-24.8.5-P2-4 | P2 | Treinadores via IndexedDB | `getAllTrainers` | Dados locais de outro contexto | Cloud + vínculos | — | — |
| R-24.8.5-P2-5 | P2 | `saldo_voz_extra` compartilhado entre tenants | 025b L237–240 | Recarga B2C drena em qualquer academy | Aceitar regra ou separar saldo por tenant | Produto | — |
| R-24.8.5-P3-1 | P3 | Duplo UPDATE convite no cliente | inviteService L285+ | Ruído operacional | Remover update redundante | — | — |

**Itens 024.8.3 mitigados no repo (condicionais ao apply 025b):** L-P1-1 link_staff, L-P1-2 voz/extra, L-P1-4 fallback IDB (parcial), L-P1-5 (parcial), L-P1-6 consume lock (parcial).

---

## L. Correções necessárias (por prioridade)

1. **P0:** Checklist Hosted — versões aplicadas 024/025/025b; smoke 013 redeem.
2. **P1:** Migration baseline `invites` + políticas; RLS `company_licenses` multi-tenant.
3. **P1:** Garantir deploy **atômico** app (3-arg RPC) + 025b.
4. **P2:** Alinhar `verificar_limite` com locks ou documentar consume como única fonte de débito.
5. **P2:** Completar AdminDashboard / trainers cloud.
6. **P2:** `acceptInvite` validar `userId === auth.uid()`; compensação se `UPDATE users` falhar.

---

## M. Pendências PostgreSQL real

- Concorrência dupla em `academy_consume_usage` (voz e texto).
- Duplo aceite do mesmo convite (duas sessões).
- Apply 025b sem tabela `invites`.
- Policies `company_licenses` com usuário só `company_memberships`.

---

## N. Pendências confirmação Hosted

- Estado atual das migrations 010–025.
- Existência e schema de `invites`.
- Bloqueio efetivo RPC 013.
- RLS efetiva vs. arquivos legados no repo.

---

## O. Parecer final — respostas objetivas

| # | Pergunta | Resposta |
|---|----------|----------|
| 1 | 025b protege aceite de convites? | **Sim no desenho**, com ressalvas (schema `invites`, portador do código, apply parcial). |
| 2 | Consumo mensal protegido contra concorrência? | **Parcial** no `consume` 025b; **não** em `verificar`; **não comprovado** em PG. |
| 3 | Saldo extra de voz correto? | **Sim** no `consume` 025b vs. 016; compartilhamento inter-tenant do extra é **decisão comercial**. |
| 4 | Frontend respeita tenant ativo? | **Parcial** — melhorias reais; gaps em AdminDashboard e trainers. |
| 5 | Fallback IndexedDB seguro? | **Melhor** (opt-in); risco demo `default-gym` permanece baixo (P2). |
| 6 | Arquitetura multiacademia coerente? | **Mais coerente** que 024.8.3; RLS legada enfraquece listagem cloud. |
| 7 | B2C preservado? | **Sim** via RPCs 016 B2C; aluno academia exige `company_id`. |
| 8 | Ordem migrations correta? | **Sim** no repo (inclui 025b como 19). |
| 9 | Pronto para preparação validação Hosted? | **Sim, com ressalvas** — pacote técnico razoável para **staging**, não prod. |
| 10 | Condições que impedem apply remoto imediato? | P0 Hosted drift; P1 `invites` + RLS; obrigatoriedade 025b; testes PG ausentes. |

**Classificação:** **APROVADO COM RESSALVAS**

---

## Confirmação operacional (024.8.5)

- Nenhum arquivo de **código** foi alterado nesta fase (somente criação deste relatório).
- Nenhum SQL remoto executado.
- Nenhum acesso ao Hosted.
- Nenhuma migration aplicada.
- Nenhum commit, push ou deploy.

**O sistema não está pronto para produção.**