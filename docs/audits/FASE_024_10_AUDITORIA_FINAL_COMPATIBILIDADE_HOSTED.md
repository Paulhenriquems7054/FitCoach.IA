# FASE 024.10 — Auditoria final de segurança, compatibilidade e prontidão para implementação

**Projeto:** FitCoach.IA  
**Data:** 2026-11-26  
**Modo:** READ-ONLY na análise; **único artefato criado:** este relatório.  
**Supabase Hosted:** produção única; **sem acesso do Cursor**. Evidências Hosted = resultados manuais do proprietário (SQL Editor) citados neste documento ou em fases anteriores documentadas.

**Classificação geral:** **NÃO APTO PARA IMPLEMENTAÇÃO NO HOSTED** (aplicação de migrations ou correções no Supabase de produção / go-live das Fases 024–025).  
**Complemento:** **APTO COM RESSALVAS** apenas para **trabalho local no repositório** (planejamento, testes, migrations *em disco* não aplicadas), desde que **não** haja deploy, apply SQL em produção ou assumeção de paridade Hosted.

**Ressalva de atualização (evidência `invites`, consultas B-04/B-05):** os privilégios B-05 abaixo foram **confirmados** na consulta fornecida pelo proprietário durante a auditoria FASE 024.10. Devem ser **reexecutados** (mesmo SQL B-05 + B-04/A-08) antes de atestar o **estado atual** do Hosted ou autorizar apply/liberação — a incerteza remanescente é apenas **mudança posterior** no banco, não lacuna no resultado histórico.

---

## A. Resumo executivo

| Tema | Síntese |
|------|---------|
| **`invites` no Hosted** | B-04: RLS **desabilitado**, **zero políticas**. B-05: privilégios **completos** em `anon`, `authenticated` e `service_role` (DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE; `is_grantable = NO`). Colunas e CHECK `student` \| `personal` confirmados. **Risco CRÍTICO:** exposição/manipulação de convites entre academias via API **sem** isolamento por linha (combinação grants + RLS off). **Não** consta exploração realizada — **exposição potencial confirmada** pela configuração. |
| **Migrations 022–025b (repo)** | Pacote local **coerente** com arquitetura join_code + multi-tenant; **sem evidência** de apply integral no Hosted (histórico `schema_migrations` já reportado ausente em 024.3). |
| **Conflito trigger × redeem (local)** | `022` + `023` → incompatibilidade lógica na primeira adesão (P0). **Não confirmado no Hosted** (falta G-TRG-01 + JOIN-REDEEM-01). |
| **`academias_id`** | Fora de `billing_changed` no repo (`022` L661–694). Relato Hosted: não protegido. **Parcialmente confirmado**; reforço pendente. |
| **Convites staff** | App depende de `025b` + `invites`; RPC não atualiza `users`; fluxo **não atômico** no TS. Hosted: tabela existe mas **sem RLS**. |
| **B2C / billing** | Stripe, Cakto, cupons e RPCs 016 permanecem legados ativos no Hosted (docs 024.3–024.4). **Não remover** sem cutover planejado. |

---

## B. Matriz de evidências

| Evidência | Classificação |
|-----------|----------------|
| `invites`: RLS off, sem policies, colunas listadas, CHECK `student`/`personal` (B-04) | **Confirmado no Hosted** (proprietário, FASE 024.10; alinhado `FASE_024_4` §15 — evidência histórica documentada) |
| `invites`: grants B-05 — ver lista exata § C.1 | **Confirmado no Hosted** (consulta B-05 fornecida pelo proprietário na FASE 024.10) |
| `schema_migrations` ausente | **Confirmado no Hosted** (`FASE_024_3`) |
| Privilégios amplos cupons / triggers legados | **Confirmado no Hosted** (`FASE_024_3` / `024.4`) |
| `validate_master_code` para `anon` | **Confirmado no Hosted** (`FASE_024_4` §15) |
| `academias_id` fora do trigger | **Confirmado no Hosted** (relato proprietário) + **Confirmado somente no repositório** (`022` L661–694) |
| Conflito `redeem_join` × UPDATE 023 | **Confirmado somente no repositório** | 
| `link_staff` 3-arg, `company_monthly_usage`, corpo redeem | **Não verificado** (Hosted) |
| Apply migrations 022–025b | **Bloqueio** — sem catálogo fechado |
| Exposição REST em `invites` (RLS off + grants B-05) | **Exposição potencial confirmada** (B-04 + B-05); efeitos por privilégio: **inferência técnica** PostgREST (não equivale a pentest realizado) |

---

## C. Achados de segurança

### C.1 — Tabela `public.invites` (auditoria prioritária)

#### Evidência Hosted (proprietário, FASE 024.10)

**Consulta B-05 (fornecida):**

```sql
SELECT grantee, privilege_type, is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'invites'
ORDER BY grantee, privilege_type;
```

**B-04 (confirmado na mesma auditoria):** RLS **desabilitado**; **nenhuma** política RLS em `public.invites`.

**Colunas (confirmadas):** `id`, `academy_id`, `created_by_user_id`, `invited_role`, `code`, `status`, `expires_at`, `created_at`.

**`invited_role` (confirmado):** CHECK restrito a `student` e `personal`.

**B-05 — privilégios concedidos (resultado fornecido):**

| `grantee` | `privilege_type` | `is_grantable` (todos os listados abaixo) |
|-----------|------------------|-------------------------------------------|
| **anon** | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE | **NO** |
| **authenticated** | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE | **NO** |
| **service_role** | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE | **NO** |
| **postgres** | Conjunto administrativo (inclui grants com `is_grantable = YES` em linhas próprias do papel) | Conforme resultado da consulta |

**Interpretação B-05 (`is_grantable = NO`):** indica que o papel **não pode repassar** aquele privilégio a outros papéis; **não** significa ausência do privilégio. Os tipos listados para `anon`, `authenticated` e `service_role` foram **efetivamente concedidos** na evidência apresentada.

**Tipo de evidência:** resultado **histórico** da coleta manual (FASE 024.10). **Estado atual** do Hosted: **não reconfirmado** neste documento após a data da consulta — reexecutar B-04/B-05 antes de apply ou GO.

**Pontos ainda desconhecidos (não são lacunas de B-05):** políticas futuras após correção; impacto efetivo em cada rota PostgREST sem teste controlado em staging.

#### Evidência local

| Consumidor | Operação | Arquivo |
|------------|----------|---------|
| `createInvite` | INSERT | `services/inviteService.ts` L68–77 |
| `validateInvite` | SELECT por `code` | L95–99 |
| `acceptInvite` | SELECT + indireto RPC; UPDATE `invites` L286–289 | L135–293 |
| `link_staff_company_membership` | SELECT `FOR UPDATE` + UPDATE `status` | `025b` L42–90 |
| `ActivationSuccessPage` | SELECT convite `student` pending | `pages/ActivationSuccessPage.tsx` L61–68 |
| `getInviteUsageHistory` / `logInviteUsage` | `invite_usages` (tabela distinta) | `inviteService.ts` L307–412 |

**RPC SECURITY DEFINER que toca `invites`:** apenas `link_staff_company_membership` (`025b_remediation_multiacademy_security.sql` L42–90). Valida `auth.uid()`, convite, empresa e papel; marca `accepted` **dentro** da RPC.

**DDL numerada:** não há `CREATE TABLE invites` em `supabase/migrations/022–025b` — esquema Hosted é **legado ou manual**.

#### Interpretação B-04 + B-05

- Cada linha em `role_table_grants` = um **privilégio concedido** ao `grantee`.
- Com **RLS desligado** (B-04), privilégios de tabela em `anon`/`authenticated` aplicam-se a **todas** as linhas de `invites`, sem isolamento por academia.

#### Risco específico `TRUNCATE` (B-05 confirmado)

- O privilégio **TRUNCATE** está concedido a `anon`, `authenticated` e `service_role` na evidência fornecida.
- **TRUNCATE não é filtrado por RLS** — remoção em massa da tabela seria possível para quem possuir o privilégio e conseguir invocar a operação (via SQL direto ou superfícies que o exponham), independentemente de políticas por linha.
- **Não** se afirma que `TRUNCATE` foi executado em produção; trata-se de **superfície de ataque / erro operacional** documentada pelos grants.

#### Operações via API REST (Supabase/PostgREST) — inferência técnica

Com B-04 + B-05 confirmados, papéis `anon` e `authenticated` dispõem pelo menos de SELECT, INSERT, UPDATE, DELETE (e demais listados). Efeito típico:

| Privilégio | Efeito típico na API |
|------------|----------------------|
| `SELECT` | Listar/ler convites de **qualquer** academia (incl. `code`) |
| `INSERT` | Criar convites arbitrários |
| `UPDATE` | Marcar convites como `accepted`, alterar `status`, reuso de código |
| `DELETE` | Apagar registro de convite |
| `TRUNCATE` | Ver § risco TRUNCATE (fora do escopo RLS) |

**Exposição potencial confirmada** pela combinação grants + RLS off. **Não** consta exploração ou pentest realizado.

#### Riscos concretos multi-tenant

1. **Leitura cross-academy** de códigos `pending`.
2. **Aceitação ou invalidação** de convite de terceiros sem passar pela RPC.
3. **Criação** de convites maliciosos apontando `academy_id` alheio (se INSERT concedido).
4. **Staff:** mesmo com `025b`, atacante com UPDATE direto pode competir com RPC (`FOR UPDATE` na RPC não protege contra UPDATE concorrente via REST se ambos permitidos).

**Gravidade:** **CRÍTICO** — **B-04** (RLS off, zero policies) **+ B-05** (privilégios amplos em `anon`/`authenticated`/`service_role`) + dependência do app e da RPC `link_staff` na tabela. Classificação baseada na **evidência histórica fornecida**; revalidar antes de apply.

**Correção recomendada (não aplicar nesta fase):**

1. `ENABLE ROW LEVEL SECURITY` em `invites`.
2. Policies: admin da empresa cria convites; destinatário lê convite próprio por fluxo restrito; **proibir** INSERT/UPDATE/DELETE direto do cliente em `code`/`status` — preferir RPC única.
3. `REVOKE` mutações de `anon`; mínimo necessário em `authenticated`.
4. Alinhar `invited_role` CHECK ao modelo staff (PT) vs bloqueio aluno no app.
5. Migration numerada no repo versionando DDL + RLS (futura 024.10+).

---

### C.2 — Demais achados

| ID | Achado | Gravidade | Evidência |
|----|--------|-----------|-----------|
| S-02 | Conflito local trigger 022 × redeem 023 | **CRÍTICO** se apply ambos | Repo: `022` L644–651 vs `023` L174–182 |
| S-03 | `academias_id` mutável (trigger + possível UPDATE cliente) | **ALTO** | Repo + relato Hosted |
| S-04 | `inviteService` não atômico; UPDATE `users` pós-RPC | **ALTO** | `inviteService.ts` L210–268 |
| S-05 | `acceptInvite` sem `userId === auth.uid()` | **MÉDIO** | L135 |
| S-06 | `validate_master_code` para `anon` (Hosted histórico) | **ALTO** | `FASE_024_4` |
| S-07 | Join code / migrations 022+ possivelmente não aplicados | **ALTO** | Repo vs Hosted inconclusivo |
| S-08 | Cupons ativos + triggers; descontinuação produto pendente | **MÉDIO** | `FASE_024_3` |
| S-09 | `ActivationSuccessPage` ainda busca convite `student` | **INFORMATIVO** | L61–68; adesão aluno oficial = join_code |

---

## D. Matriz de compatibilidade (schema Hosted vs local)

| Objeto | Local (repo) | Hosted | Compatibilidade |
|--------|--------------|--------|-----------------|
| `invites` | Usado; sem DDL 022–025b | Existe; RLS off; B-05 grants completos anon/auth | **Divergente** (segurança **CRÍTICA**) |
| `companies.join_code` | `022` | **Não verificado** | **Inconclusivo** |
| `company_memberships` | `022` CREATE + RLS | **Não verificado** | **Inconclusivo** |
| `company_monthly_usage` | `025` | **Não verificado** | **Inconclusivo** |
| `redeem_company_join_code` | `022`/`023` | **Não verificado** | **Inconclusivo** |
| `link_staff_company_membership` | `025`/`025b` | **Não verificado** | **Inconclusivo** |
| RPC 013 | Stub `024` | **Não verificado** | **Inconclusivo** |
| `protect_users_billing_columns` | `022` L582–701 | **Não verificado** | **Inconclusivo** |
| `invite_usages` | App opcional | **Não verificado** | **Inconclusivo** |

---

## E. Auditoria de RPCs (resumo)

| Função | Existe local | Hosted | Assinatura local (última) | SD | `search_path` | Validação chave |
|--------|--------------|--------|---------------------------|-----|---------------|-----------------|
| `preview_academy_activation_code` | `024` L7+ | **NV** | `(p_code TEXT)` | Sim | `pg_catalog, public` | Stub |
| `redeem_academy_activation_code` | `024` L26+ | **NV** | `(p_code TEXT)` | Sim | idem | `auth.uid()` + stub |
| `redeem_company_join_code` | `023` | **NV** | `(p_code TEXT)` | Sim | idem | `auth.uid()`, rate limit, `FOR UPDATE` company |
| `preview_company_join_code` | `022` | **NV** | `(p_code TEXT)` | Sim | idem | sem auth obrigatória (preview) |
| `link_staff_company_membership` | `025b` | **NV** | `(uuid, text, text)` | Sim | idem | `auth.uid()` + convite |
| `academy_consume_usage` | `025b` | **NV** | `(text, int, uuid)` | Sim | idem | licença + company |
| `get_user_company_links` | `023` | **NV** | `()` | Sim | idem | `auth.uid()` |

**NV** = Não verificado no Hosted nesta auditoria.

**Grants locais esperados:** `REVOKE PUBLIC/anon`; `GRANT authenticated` nas RPCs de adesão/consumo (ex.: `025b` L101–103). **Hosted:** confirmar via **G-EXEC-01**.

---

## F. Triggers e campos protegidos

**Local — última definição consolidada:** `022_join_code_shared_adhesion.sql` L582–701.

- UPDATE trusted kinds incluem `redeem_join` (L620–623).
- Ramo `redeem_join` bloqueia mudança de `gym_id`, `academy_id`, `gym_role`, `tenant_role` (L644–651).
- `billing_changed` **não** inclui `academias_id` (L661–694).
- GUCs: `app.trusted_billing_mutation`, `app.billing_trusted_uid`.

**Conflito com `023_join_code_seat_role.sql` L174–184:** UPDATE sob `redeem_join` altera campos bloqueados no ramo — **P0 local**.

**Hosted:** corpo da função e trigger **não verificados** nesta entrega → **bloqueio** para decisão de apply 023.

---

## G. Modelo multi-tenant

| Entidade | Papel arquitetural (desejado) | Repo | Gap |
|----------|-------------------------------|------|-----|
| `companies` | Tenant B2B, limites, `join_code` | `022` | Hosted **NV** |
| `company_licenses` | Vaga aluno ativo | `022`/`023` `seat_role` | **NV** |
| `company_memberships` | Staff/PT, `consumes_seat=false` | `022` L27–46 | RLS parcial local; **NV** Hosted |
| `company_monthly_usage` | Consumo IA por tenant/mês | `025` | **NV** |
| `student_academy_links` | Legado 013 | Preservado em `024` | Dados históricos |
| `users` | Perfil + espelhos legados | Trigger 022 | Não usar campos isolados como FSOT |
| `invites` | Staff/PT individual | App + `025b` | **Hosted: sem RLS + B-05 grants amplos** |

**FSOT de autorização (código novo):** `get_user_company_links`, `company_licenses`, `company_memberships` (`userCompanyLinksService.ts`, `academiaLimitsService.ts`).

---

## H. Join code compartilhado (024.6+)

**Local — pontos fortes (`022`):**

- `join_code` em `companies`; normalização; rate limit; `FOR UPDATE` na empresa.
- Licença + membership; contagem de vagas; eventos/attempts.
- Aluno: `inviteService` bloqueia convite individual (L145–148); `joinCodeService.ts` → RPCs.
- Master: `023b` owner-only; alunos → join code.

**Gaps:**

- Trigger × redeem 023 (P0).
- REVOKE `join_code` SELECT cliente (`022` L572+).
- Hosted pode não ter colunas/RPCs.

**Convites aluno históricos:** dados em `invites` com `student` — UI `ActivationSuccessPage` ainda consulta; não deve reativar fluxo de adesão individual.

---

## I. Cobrança e compatibilidade

| Fluxo | Preservar | Notas |
|-------|-----------|-------|
| Cakto webhooks | Sim | Edge `cakto-webhook`; service_role |
| Stripe | Sim | Checkout + webhook |
| Cupons | Descontinuar produto **depois** | Hosted ativo (`024.3`); triggers legados |
| B2C consumo | Sim | `consume_b2c_*`, `usageLimitService.ts` |
| Recargas / `saldo_voz_extra` | Sim | `025b` consumo voz |

**Não** remover tabelas/RPCs de billing sem mapa de dependências e cohort de usuários.

---

## J. Matriz migrations

| Migration | Existe local | Evidência Hosted | Dependências | Conflitos | Situação |
|-----------|--------------|------------------|--------------|-----------|----------|
| 022 | Sim | **NV** | companies, licenses, trigger | Com 023 redeem se trigger 022 ativo | **Inconclusivo** |
| 022b | Sim | **NV** | 022 | — | **Inconclusivo** |
| 023 | Sim | **NV** | 022 | Trigger redeem_join | **Inconclusivo** |
| 023b | Sim | **NV** | master | — | **Inconclusivo** |
| 024 | Sim | **NV** | 013 | — | **Inconclusivo** |
| 025 | Sim | **NV** | 016 consumo | DROP overload 2-arg | **Inconclusivo** |
| 025b | Sim | **NV** | 025, **`invites`** | Precisa tabela invites | **Inconclusivo** |

**Risco de dados:** apply parcial de 022 sem 023b/024 pode deixar bypasses 013/master; apply 023 sem corrigir trigger pode **quebrar adesão**.

---

## K. Riscos de implementação (o que pode quebrar)

| Área | Risco |
|------|--------|
| Usuários ativos | Apply trigger/redeem incorreto → falha em join ou UPDATE perfil |
| Vínculos | `invites` aberto → convites falsos; inconsistência staff |
| Assinaturas | Touch em `users` billing; webhooks intactos se não alterados |
| Cobrança | Remover cupons/triggers antes de cutover |
| Histórico | `student_academy_links`, convites `student` legados |

---

## L. Plano recomendado (futuro — sem execução agora)

### Etapa 0 — Evidência Hosted (proprietário)

Executar pendências §M antes de qualquer apply.

### Etapa 1 — P0 segurança Hosted

1. Endurecer `invites` (RLS + REVOKE + RPC).
2. Confirmar/corrigir par trigger + `redeem_company_join_code`.
3. Proteger `academias_id` + revisar grants `users`.

### Etapa 2 — P1 apply estruturado (staging primeiro)

1. 022 → 022b → 023 (com fix trigger/redeem) → 023b → 024 → 025 → 025b.
2. Validar `link_staff` único 3-arg.

### Etapa 3 — P1 código app

1. `inviteService` atômico; remover UPDATE redundante.
2. Consumo só RPC 3-arg; remover reset cliente legado se 025b ativo.

### Etapa 4 — P2

Trial/cupom cutover; documentação; limpeza master/013 UI.

---

## M. Pendências do proprietário (SQL READ-ONLY)

| Consulta | Verifica | Decisão dependente |
|----------|----------|-------------------|
| **B-05 (reconfirmação)** | Estado **atual** igual ao histórico? | GO apply / liberação após correção |
| **B-04 / A-08** em `invites` | `rls_enabled` ainda false? | Confirma persistência do risco |
| **G-TRG-01** | Corpo trigger + triggers `users` | Apply 023; P0 adesão |
| **JOIN-REDEEM-01** | Corpo redeem | Idem |
| **G-EXEC-01** | Existência vs EXECUTE | App funcionará? |
| **E-04b** | Overloads `link_staff` | 025 vs 025b |
| **D-01 / D-02** | `company_monthly_usage` + consumo | Apply 025b |
| **A-01** | Tabelas 022+ | Mapa apply |
| **G-USR-01** | UPDATE em `users` | R2 exploração |

---

## N. Testes antes de autorizar produção

- `services/__tests__/joinCodeService.test.ts`
- `services/__tests__/linkStaffMembershipSecurity.test.ts` (se presente)
- `services/__tests__/usageConsumptionSecurity.test.ts`
- `subscriptionValidationMultiAcademy.test.ts`
- Staging Hosted: adesão aluno nova, convite PT, consumo 2 companies, B2C voz/texto
- **Não** usar mocks como prova de produção

---

## O. Decisão final (perguntas obrigatórias)

1. **O Cursor pode começar implementações locais?**  
   **Sim, com ressalvas:** planejamento, migrations e código **apenas no repositório**, testes unitários, documentação. **Não** apply Hosted, **não** deploy.

2. **Componentes implementáveis com segurança (local):**  
   - Rascunho migration `invites` RLS (sem apply).  
   - Refatoração `inviteService` (atômico, `auth.uid()`).  
   - Testes e alinhamento TS a 3-arg `link_staff`.  
   - Fixes documentados trigger/redeem **em SQL de migração futura**.

3. **Aguardar confirmação Hosted:**  
   - Todo apply 022–025b.  
   - Qualquer afirmação sobre adesão aluno em produção.  
   - Consumo `company_monthly_usage`.

4. **Riscos que impedem implementação (produção):**  
   - `invites`: B-04 + B-05 confirmados na coleta FASE 024.10 (RLS off; DELETE/INSERT/SELECT/TRUNCATE/UPDATE/etc. em `anon` e `authenticated`).  
   - Catálogo Hosted desconhecido vs 023/025b.  
   - Conflito trigger/redeem não resolvido no banco real.

5. **Próxima fase recomendada:**  
   **024.10.2** — Reconciliação fechada (pendências §M exceto B-05 histórico); **024.10.3** — Implementação local + staging; **reexecutar B-04/B-05** antes de GO produção; GO somente após staging e checklist §N.

---

## P. Referências locais (evidência)

| Artefato | Caminho |
|----------|---------|
| Trigger | `supabase/migrations/022_join_code_shared_adhesion.sql` L582–701 |
| Redeem 023 | `supabase/migrations/023_join_code_seat_role.sql` L78–202 |
| Stub 013 | `supabase/migrations/024_deprecate_rpc_013_student_adhesion.sql` |
| link_staff | `supabase/migrations/025b_remediation_multiacademy_security.sql` L12–106 |
| Invites app | `services/inviteService.ts` |
| Join aluno | `services/joinCodeService.ts` |
| Consumo | `services/academiaLimitsService.ts` |
| Pacote SQL coleta | `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql` |
| Hosted histórico | `docs/FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md`, `docs/FASE_024_4_AUDITORIA_DEPENDENCIAS_APLICATIVO_INTEGRACAO_COMERCIAL.md` |

---

---

## Q. Registro FASE 024.10.1 (correção documental B-05)

- Atualizado neste relatório: evidência **completa** B-05; removida menção a privilégios “pendentes”.
- Veredicto geral inalterado: **NÃO APTO PARA IMPLEMENTAÇÃO NO HOSTED** até endurecimento de `invites` (e demais bloqueios §O), com **reconfirmação** B-04/B-05 antes de apply.

**Fim do relatório.** Aguardar **autorização expressa** do proprietário antes de qualquer implementação ou alteração no Hosted.