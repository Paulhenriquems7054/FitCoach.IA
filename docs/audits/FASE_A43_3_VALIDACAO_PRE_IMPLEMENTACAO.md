# FASE A43.3 — Validação pré-implementação (cadastro / `public.users`)

**Data:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA  
**Supabase (evidências):** `dbugchiwqwnrnnnsszel`  
**Modo:** READ-ONLY — análise e documentação  
**Fontes:** A43.1, A43.2, A42, A41.1, repositório local  
**SQL pendências:** `docs/sql/FASE_A43_3_CONSULTAS_READONLY_PENDENCIAS.sql`

---

## 1. Resumo executivo

A A43.3 revisa o plano A43.2 **antes** de qualquer autorização de implementação no Hosted. O diagnóstico **P0** da A43.1 permanece válido. O repositório confirma **zero** chamadas `.rpc` a `create_auth_user` / `insert_user_profile_after_signup` no runtime TS/Edge; o cadastro principal usa `auth.signUp` + `handle_new_user`.

**Pendências que ainda impedem “implementação Hosted com segurança plena”:**

| ID | Pendência | Impacto |
|----|-----------|---------|
| P-A41.1-C | Paste SQL de grants tabela/coluna | Matriz de privilégios incompleta |
| P-F-EXIST | `link_staff_company_membership` no Hosted | Fluxo `acceptInvite` staff |
| P-DASH | Confirmação visual Reference ID | Gate operacional |
| P-EXT | Consumidores externos PostgREST | Risco operacional na Onda 1 REVOKE |

**Revisão do SQL proposto (A43.2):** estrutura e ordem **aprovadas com ressalvas** — corrigir `REVOKE ALL` → `REVOKE EXECUTE`, fundir corpo UPDATE com **046** (não 018 puro), patch `trial` no assert, validar assinaturas RPC antes do REVOKE.

**Classificação desta fase:** ver `FASE_A43_3_DECISAO_GO_NO_GO.md` (**GO CONDICIONAL**).

---

## 2. Evidências analisadas

| Artefato | Uso na A43.3 |
|----------|----------------|
| `FASE_A43_1_ENCERRAMENTO_FORMAL.md` | Baseline triggers, P0, lacunas |
| `FASE_A43_1_FECHAMENTO_EVIDENCIAS_HOSTED.md` | F-ACL, CONSTRAINTS (`subscription_status`), INSPECT-ASSERT |
| `FASE_A43_2_PLANO_CORRECOES_SEGURANCA_INSERT.md` | Ondas, testes, rollback |
| `FASE_A43_2_MATRIZ_DEPENDENCIAS_CADASTRO.md` | Dependências REVOKE/INSERT |
| `FASE_A43_2_SQL_PROPOSTO_NAO_EXECUTAR.sql` | Revisão §8 |
| `FASE_A41_1_COMPLEMENTACAO_EVIDENCIAS.md` | Narrativa H-06 grants (sem paste C) |
| Migrations `006`, `007`, `018`, `025b`, `033`, `046` | Desenho local vs Hosted |
| Código: `LoginPage.tsx`, `supabaseService.ts`, `inviteService.ts`, Edge `platform-provision-gym-admin` | Fluxos e `trial` |

O agente **não** executou SQL no Hosted nesta fase.

---

## 3. Validação A — Grants tabela e coluna (A41.1-C)

### 3.1 Inventário disponível

| Fonte | Conteúdo |
|-------|----------|
| **H-06 (A40/A41 narrativa)** | Grants amplos de **tabela** e **coluna** para `anon` / `authenticated`; colunas citadas: `security_settings`, `subscription_status`, `tenant_role`, `username`, `data_permissions` |
| **A41.1-C1/C2** | **Não colado** pelo responsável |
| **RLS (A43.1 POLICIES)** | INSERT `WITH CHECK (true)` confirmado |
| **Trigger (A43.1)** | `protect_users_billing_columns` **só UPDATE** — não restringe INSERT |
| **Migrations locais** | Sem `GRANT` explícito centralizado em `users` nas migrations numeradas 010–018 (privilégios default Supabase + histórico) |

### 3.2 Matriz obrigatória

Legenda evidência: **H-06** = narrativa auditada; **RLS** = policy Hosted confirmada; **TRG** = trigger; **PEND** = requer A43.3-GRANT/COL.

Risco combina grant + RLS + trigger (estado **atual** Hosted).

| Coluna | Papel | SELECT | INSERT | UPDATE | Evidência | Risco |
|--------|-------|--------|--------|--------|-----------|-------|
| `id` | anon | PEND | PEND | PEND | PEND | **P1** |
| `id` | authenticated | PEND | PEND* | PEND | PEND + RLS own row | **P1** |
| `email` | anon | PEND | PEND | PEND | PEND | **P1** |
| `email` | authenticated | PEND | PEND* | PEND | PEND | **P1** |
| `role` | anon | H-06 narrativa | H-06 + INSERT policy true | H-06 | TRG só UPDATE | **P0** |
| `role` | authenticated | H-06 | INSERT true + assert NL | H-06 parcial TRG UPDATE | Gap INSERT | **P0** |
| `tenant_role` | authenticated | H-06 | idem | TRG UPDATE | Gap INSERT | **P0** |
| `gym_role` | authenticated | PEND | PEND | TRG UPDATE | PEND | **P1/P0** |
| `academy_id` | authenticated | PEND | INSERT true | TRG UPDATE / RPC redeem | PEND | **P0** |
| `gym_id` | authenticated | PEND | INSERT true | join RPC | PEND | **P0** |
| `access_blocked` | authenticated | PEND | PEND | PEND | PEND | **P1** |
| `plan_type` | authenticated | H-06 | INSERT true | TRG UPDATE | Gap INSERT | **P0** |
| `subscription_status` | authenticated | H-06 | INSERT true | TRG UPDATE | CHECK sem trial | **P0** |
| `trial_ends_at` | authenticated | PEND | PEND | PEND | Coluna pode não existir (A43.3-COL-C3) | **PEND** |
| `subscription_expires_at` | authenticated | PEND | PEND | PEND | Repo usa `expiry_date` / `trial_end_date` | **PEND** |
| `data_permissions` | authenticated | H-06 | PEND | H-06 | Sensível | **P0/P1** |
| `security_settings` | authenticated | H-06 | PEND | H-06 | Sensível | **P0/P1** |

\* INSERT: policy `WITH CHECK (true)` **confirmada** — qualquer grant INSERT efetivo amplia superfície.

**Conclusão A:** A41.1-C **não reconciliada** com paste; narrativa H-06 + gap INSERT/trigger sustentam **P0** em colunas de papel/plano. Executar blocos **A43.3-GRANT-\*** e **A43.3-COL-\*** antes do apply Hosted.

---

## 4. Validação B — `link_staff_company_membership`

| Item | Resultado |
|------|-----------|
| **Existe no Hosted?** | **PENDENTE** — ausente em F-META A43.1; consulta **A43.1-F-EXIST** não colada na íntegra. Não concluir “inexistente”. |
| **Existe no repositório?** | **Sim** — `025b_remediation_multiacademy_security.sql` (3 args); `025` versão 2-arg **DROP** na 025b |
| **Assinatura** | `link_staff_company_membership(p_company_id uuid, p_role text, p_invite_code text) RETURNS jsonb` |
| **SECURITY** | SECURITY DEFINER; `search_path = pg_catalog, public` |
| **EXECUTE (repo)** | REVOKE PUBLIC/anon; GRANT **authenticated** |
| **Chamadores TS** | `services/inviteService.ts` L210–216 (`acceptInvite` staff) |
| **Edge Functions** | **Nenhum** |
| **Outras RPCs** | Não chama outras RPCs; muta `company_memberships`, `invites` |
| **auth.uid()** | **Sim** — retorna `not_authenticated` se nulo |
| **Autorização** | Convite `pending`, código, empresa, papel alinhado; rejeita `student` |
| **Vínculo terceiros** | Só `uid := auth.uid()` na membership — **não** aceita `p_user_id` arbitrário |
| **Escalada** | Mitigada vs 025 original (sem convite); risco residual se 2-arg antiga ainda existir no Hosted |
| **Compatibilidade A43.2** | **Alta** — não depende de INSERT cliente em `users`; Onda 2 não deve bloquear RPC |
| **Risco** | **P1** se Hosted **sem** 025b (app quebra convite staff); **P2** se presente |

**Nota:** `acceptInvite` ainda faz **UPDATE direto** em `users` (`academy_id`, `tenant_role`) após RPC — depende de RLS + trigger UPDATE (já ativo no Hosted).

---

## 5. Validação C — Identidade do projeto Hosted

| Evidência | Resultado |
|-----------|-----------|
| `supabase/.temp/project-ref` | `dbugchiwqwnrnnnsszel` |
| `.temp/project-ref` (raiz) | Ausente |
| Relatórios A40–A43 | Referenciam o mesmo ref |
| Paste SQL A43.1 | Coerente com inventário FitCoach (funções join/master citadas no repo) |
| **Dashboard visual** | **Não documentado** nesta cadeia |

**Instrução ao responsável (obrigatória antes de apply Hosted):**

1. Abrir [Supabase Dashboard](https://supabase.com/dashboard) → projeto FitCoach.IA.  
2. **Settings → General → Reference ID** = `dbugchiwqwnrnnnsszel`.  
3. Registrar data/hora e responsável no ticket interno ou colar screenshot sanitizada.

**Classificação:** identidade **coerente por artefatos locais e narrativa**, **não confirmada** só por `.temp/project-ref` (regra do briefing).

---

## 6. Validação D — Consumidores externos dos RPCs P0

| Consumidor | Evidência | Status |
|------------|-----------|--------|
| Aplicação web (TS) | Grep: zero `.rpc('create_auth_user'\|'insert_user_profile_after_signup')` | **Não usa** |
| Edge Functions | Grep em `supabase/functions/**` — zero | **Não usa** |
| Triggers | `handle_new_user` não chama insert RPC | **Não usa** |
| Outras RPCs | `pg_depend` local não mapeado no Hosted; sem evidência de CALL | **NÃO CONFIRMADO — EXIGE VALIDAÇÃO OPERACIONAL** |
| Scripts administrativos | `create_default_users_complete.sql`, `006`, docs `CRIAR_USUARIO_TESTE_V2.sql`, `testar_funcao_rpc*.sql` | **Uso manual possível** |
| Integrações externas | Sem inventário de API keys / parceiros no repo | **NÃO CONFIRMADO — EXIGE VALIDAÇÃO OPERACIONAL** |
| PostgREST externo | Qualquer cliente com `anon` key pode invocar se EXECUTE concedido (F-ACL A43.1) | **Superfície ativa P0** |
| Jobs/agendamentos | Nenhum pg_cron referenciando funções no grep repo | **Não encontrado no repo** |

**Limitações Supabase:** logs PostgREST/API não foram analisados nesta fase; métricas de invocação RPC requerem painel ou observabilidade externa.

**Risco REVOKE Onda 1:** **Baixo** para app em produção; **Médio** para runbooks manuais e **desconhecido** para integrações externas → recomendar janela de comunicação + consulta logs antes do REVOKE.

---

## 7. Validação E — Compatibilidade `subscription_status` / `trial`

### 7.1 Hosted (confirmado A43.1 CONSTRAINTS)

CHECK `users_subscription_status_check`: **`active`, `inactive`, `expired` apenas** — sem `trial`.

### 7.2 Matriz de fluxos

| Fluxo | Grava `trial` em `public.users.subscription_status`? | Ativo? | CHECK Hosted |
|-------|------------------------------------------------------|--------|--------------|
| `LoginPage` signUp (cloud) | **Não** — usa trigger; trial só em **IndexedDB** (`userData.subscriptionStatus = 'trial'`) | Ativo | OK no cloud |
| `handle_new_user` Hosted atual | Provável `active` (estilo 007) | Ativo | OK |
| `handle_new_user` local **018** | `active` | NL Hosted | OK |
| `authService.signUp` (`supabaseService.ts`) | **`active`** explicitamente L748 | Legado UI (`LoginOrRegister`?) | OK se INSERT ocorrer |
| `insert_user_profile_after_signup` (Hosted) | Parâmetro `p_subscription_status` — caller pode passar `trial` | RPC P0 | **Falha CHECK** se `trial` |
| `create_auth_user` | Não insere `users` diretamente no script principal | Manual | N/A |
| `platform-provision-gym-admin` / bootstrap | Via `_redeem_master_code_apply` / provision — ver **027/029** (`WHEN 'trial'`) | Ativo | Depende corpo Hosted |
| `redeem_company_join_code` | UPDATE espelhos, não trial típico | Ativo | Geralmente OK |
| `redeem_master_code` | Pode aplicar plano trial em **companies** / owner user via trusted | Ativo | Validar corpo Hosted |
| Assert local **018** | Permite `trial` no INSERT self-service | NL Hosted | **Incompatível** se copiado sem patch |
| UI / serviços leitura | `trialAccessService`, `subscriptionService`, tipos `types.ts` | Ativo | Lógica app usa `trial` em memória/SELECT |

### 7.3 Recomendação (sem alterar CHECK nesta fase)

1. No pacote de implementação: assert e INSERT autocadastro **somente `active`** (ou `inactive` se negócio exigir).  
2. Trial B2C: continuar em `expiry_date` / `trial_end_date` / `ai_trial_*` / tabelas assinatura — **não** em `subscription_status='trial'` no Hosted até migration comercial.  
3. Remover INSERT legado `authService.signUp` na fase de código (A43.2).  
4. A43.2 **correto** ao sinalizar patch do assert — reforço A43.3.

---

## 8. Validação F — Revisão de segurança do SQL proposto (A43.2)

### 8.1 Onda 1 — REVOKE

| Ponto | Avaliação |
|-------|-----------|
| Assinaturas | Exemplo `insert_user_profile_after_signup` com 9 tipos — **validar com A43.2-VAL-01**; Hosted pode diferir de `006` |
| Overloads | Possível múltiplos `oid` — REVOKE por assinatura **completa** |
| `REVOKE ALL` vs `EXECUTE` | **Achado:** comentário usa `REVOKE ALL` — preferir **`REVOKE EXECUTE`** para não remover atributos desnecessários |
| Grants individuais | A43.2 cita REVOKE PUBLIC **e** anon/auth — correto; revalidar com `has_function_privilege` |
| `service_role` / postgres | Manter EXECUTE para seeds — OK |
| Rollback RB-O1 | Reabre **P0** — documentação adequada |

### 8.2 Onda 2 — Assert

| Ponto | Avaliação |
|-------|-----------|
| `auth.uid()` | **Não** validado dentro do assert — feito no **trigger** (`NEW.id = auth.uid()`) — OK se cliente não tiver EXECUTE na assert |
| Campos / papéis | Lista 018 adequada para autocadastro |
| `access_blocked` | **Não** mencionado no assert — confiar default NULL/false; considerar proibir `true` explicitamente na implementação |
| Chamada direta cliente | Sem GRANT EXECUTE — **OK** |
| `subscription_status` trial | **Incompatível Hosted** — **corrigir antes do deploy** |

### 8.3 GUC e provisionamento

| Ponto | Avaliação |
|-------|-----------|
| Manipulação por cliente | Parâmetros `app.*` em Supabase em geral **não** são setáveis por roles comuns sem privilégio; risco principal é **INSERT direto** + policy true, não spoof GUC |
| GUC como única autorização | Plano correto: **trigger** valida par `trusted_kind` + `trusted_uid` + lista de kinds |
| `handle_new_user` SD | Necessário; deve alinhar `search_path` (**018**) |
| Exceção engolida | Versão 007/Hosted pode `RAISE WARNING` e retornar — risco de usuário Auth sem perfil; tratar em testes T-01 |
| Alternativa | Database trigger `BEFORE INSERT` apenas quando `current_setting('role')` = função interna — **rejeitada** (mais frágil que GUC + trigger 018) |

### 8.4 Trigger — ordem

Ordem A43.2 (assert → handle_new_user → trigger INSERT OR UPDATE → policy) **aprovada**.

**Ressalva:** ao recriar `protect_users_billing_columns`, **fundir** ramo INSERT de 018 com corpo UPDATE de **046** (Hosted já tem corpo ~046 inativo no INSERT).

### 8.5 Policy `auth.uid() = id`

| Fluxo | Impacto |
|-------|---------|
| Cadastro cliente INSERT direto | Permitido se passar assert + trigger |
| `handle_new_user` | Executa como owner SD — tipicamente **bypass RLS**; validar teste T-01 |
| Provision / join / master | Usam RPC SD + GUC — **não** dependem da policy INSERT |
| service_role webhooks | Bypass trigger/RLS — OK |

Policy **não** substitui trigger; conjunto **adequado** se ordem respeitada.

---

## 9. Validação G — Testes e rollback

### 9.1 Revisão T-01–T-22

| Categoria | Testes | Observação A43.3 |
|-----------|--------|------------------|
| Unitário local (mocks) | Lógica assert (se extraída), mapeamento trial | Sem Hosted |
| Integração local | `npm test` `services/__tests__/` | `linkStaffMembershipSecurity.test.ts` — contrato estático |
| Supabase único (usuário real) | T-01–T-15, T-20–T-22 | **Exigem autorização** — criam Auth/users |
| Operacional | Seeds, scripts SQL | Separados; não misturar com anon key pública |

**Melhorias sugeridas:**

- T-01b: signup com email confirmation desligado/ligado.  
- T-08: `set_config` tentativa maliciosa por JWT authenticated (esperado: falha ou sem efeito + INSERT negado).  
- T-invite: `acceptInvite` staff com/sem `link_staff` no Hosted.

**Critério falha segurança:** qualquer INSERT/UPDATE não autorizado em colunas de papel/billing.

### 9.2 Rollback RB-O1–O5

| ID | Risco ao reverter |
|----|-------------------|
| RB-O1 | **Reabre P0** RPCs |
| RB-O2 | **Reabre gap INSERT** |
| RB-O3 | **Reabre policy true** |
| RB-O4 | Cadastro pode quebrar se trigger ainda INSERT OR UPDATE |
| RB-O5 | Perde GUC — cadastro trigger falha se trigger exige GUC |

Rollback parcial **perigoso** — exigir script único de revert ensaiado.

Cadastros na janela de deploy: **preservar** (sem DELETE rollback).

---

## 10. Matriz final de prontidão

| Critério | Status | Evidência | Bloqueia implementação Hosted? |
|----------|--------|-----------|-------------------------------|
| Grants tabela | PENDENTE | H-06 narrativa; falta A43.3-GRANT | **Sim** (fase grants pós-INSERT) |
| Grants coluna | PENDENTE | H-06; falta A43.3-COL | **Sim** (endurecimento completo) |
| `link_staff_company_membership` | PENDENTE | Repo 025b; F-EXIST não colado | **Condicional** (convite staff) |
| Identidade Hosted | APROVADO COM RESSALVAS | `.temp/project-ref` + narrativa | **Sim** até confirmação Dashboard |
| Consumidores externos | APROVADO COM RESSALVAS | Repo sem callers; logs pendentes | **Condicional** Onda 1 |
| Compatibilidade `trial` | CONFIRMADO (análise) | CONSTRAINTS A43.1 + código | **Não** se patch assert |
| REVOKE (plano) | APROVADO COM RESSALVAS | SQL A43.2 § Onda 1 | **Não** após VAL-01/02 |
| Assert (plano) | APROVADO COM RESSALVAS | 018 + patch trial | **Não** |
| GUC (plano) | APROVADO | 018 + análise manipulação | **Não** |
| Trigger (plano) | APROVADO COM RESSALVAS | Fundir 046+018 | **Não** após 2.1–2.2 |
| Policy (plano) | APROVADO | 018 | **Não** após trigger |
| Testes (plano) | APROVADO | T-01–T-22 revisados | **Não** (pré-execução) |
| Rollback (plano) | APROVADO COM RESSALVAS | RB-O1 P0 ao reverter | **Não** |

---

## 11. Pendências explícitas

1. Colar resultados `FASE_A43_3_CONSULTAS_READONLY_PENDENCIAS.sql` (GRANTS, COL, F-EXIST, RLS).  
2. Confirmar Reference ID no Dashboard.  
3. Revisar logs PostgREST (7 dias) por `create_auth_user` / `insert_user_profile_after_signup`.  
4. Decisão comercial futura sobre `trial` em CHECK (fora A43.3).

---

## 12. Declaração

Nesta fase **nenhuma** alteração funcional, migration apply, SQL de escrita no Hosted, deploy Edge, alteração de secret, modificação de dados, commit ou push foi realizada pelo agente.