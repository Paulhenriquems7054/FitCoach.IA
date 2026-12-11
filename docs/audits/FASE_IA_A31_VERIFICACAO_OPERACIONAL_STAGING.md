# FASE IA-A.3.1 — Verificação operacional READ-ONLY do staging

**Data:** 2025-12-08 (UTC-3)  
**Modo:** READ-ONLY absoluto  
**Artefatos criados nesta fase:** este relatório + `docs/sql/FASE_IA_A31_STAGING_READONLY.sql`  
**Referências:** `FASE_IA_A3_PLANEJAMENTO_VALIDACAO_CONTROLADA_STAGING.md`, `FASE_IA_A29_*`, governança `FASE_023_STAGING_IDENTIFICATION.md`

---

## 1. Resultado final da fase

| Classificação | **BLOQUEADA** |
|---------------|---------------|

**Motivo:** o **projeto Supabase de staging não está identificado de forma inequívoca** no repositório. Existe registro formal de **produção** (`dbugchiwqwnrnnnsszel`), explicitamente **não elegível como staging** (Fase 023-C.1.3). O Cursor **não** executou SQL remoto, **não** acessou Dashboard e **não** leu valores de `.env.local` / secrets.

Até o responsável preencher a Seção 1 (staging) em `FASE_023_STAGING_IDENTIFICATION.md` **e** colar resultados sanitizados das consultas SQL no projeto correto, **não há evidência Hosted** para migrations 030–052, Edges ou secret.

---

## 2. Respostas às perguntas obrigatórias (§12)

| # | Pergunta | Resposta |
|---|----------|----------|
| 1 | Staging identificado inequivocamente? | **Não** |
| 2 | Separação da produção comprovada? | **Parcial no repo** — produção documentada; staging **pendente** |
| 3 | Estado migrations 030–052 comprovado? | **Não** (Hosted não consultado nesta fase) |
| 4 | Tabelas, RPCs, RLS, grants verificados? | **Não** no Hosted; SQL preparado |
| 5 | Edge Functions atualizadas? | **Não verificado** |
| 6 | Secret presente? | **Não verificado** |
| 7 | Divergências local/Hosted? | **Não comprováveis** sem SQL/Dashboard |
| 8 | Depende de confirmação humana? | **Sim** — tudo o que é remoto |

---

## 3. Etapa A — Identificação do staging (repositório)

| Item | Resultado | Evidência | Tipo |
|------|-----------|-----------|------|
| Projeto Supabase **staging** | **Não registrado** | `docs/FASE_023_STAGING_IDENTIFICATION.md` L13–17: “STAGING NÃO IDENTIFICADO” | REPO |
| Project ref staging | _Pendente_ | Mesmo doc §1 tabela vazia | REPO |
| URL pública staging | _Pendente_ | `env.example` só placeholders | REPO |
| Projeto **produção** | `dbugchiwqwnrnnnsszel` | `FASE_023_C1_3_BLOQUEIO_PRODUCAO.md` L13–14; `FASE_023_STAGING_IDENTIFICATION.md` §1b | REPO |
| URL produção (pública) | `https://dbugchiwqwnrnnnsszel.supabase.co` | Idem | REPO |
| Separação comprovada | **Produção ≠ staging (política)**; staging **ausente** | C1.3 + STAGING_IDENTIFICATION | REPO |
| Risco de confusão | **Alto** | `supabase/.temp/project-ref` = `dbugchiwqwnrnnnsszel` (metadado CLI local) | REPO |
| Candidato legado | `naywfhxyjlfzqhmcklzd` | `DEPLOY_WEBHOOK_MANUAL.md` — finalidade **não confirmada** | REPO / HISTÓRICO |

**Não lido nesta fase:** `.env.local`, `.env`, `supabase/.temp/pooler-url` (podem conter credenciais).

**Interrupção remota (conforme instrução IA-A.3.1):** verificações no Hosted **não foram executadas** porque staging não está confirmado. Executar o SQL no ref de **produção** só para inventário BYOK seria **fora do escopo “staging”** e exigiria autorização explícita separada (governança 023 reprova uso de produção como staging).

---

## 4. Etapa B — Inventário do banco Hosted

| Área | Estado nesta fase |
|------|-------------------|
| Tabelas BYOK/consent | **NV** — consultas em `docs/sql/FASE_IA_A31_STAGING_READONLY.sql` blocos B1–B2 |
| RPCs | **NV** — B3–B4, B3b (`search_path`), B7–B9 |
| RLS / policies | **NV** — B6 |
| Grants tabela | **NV** — B5 |

### Evidência histórica (não substitui staging atual)

| Fonte | Data | Achado | Aplicável a |
|-------|------|--------|-------------|
| `FASE_IA_A21_AUDITORIA_HOSTED_BYOK_OPTIN.md` | 2025-12-07 | Tabelas 030/031 e RPCs `function_exists: false` | Projeto usado na A2.1 (provável `dbug…`) | SQL EDITOR HISTÓRICO |

**Inferência proibida:** assumir que staging compartilha o mesmo estado.

---

## 5. Etapa C — Edge Functions (Hosted)

| Função | Repo | Hosted |
|--------|------|--------|
| `ai-proxy` | Sim (`supabase/functions/ai-proxy/index.ts`) | **NÃO VERIFICADO** |
| `ai-byok-credential` | Sim | **NÃO VERIFICADO** |

Checklist para o responsável (Dashboard → Edge Functions), **sem** expor secrets:

- [ ] Função listada?
- [ ] Data da última implantação?
- [ ] Nome coincide com o repositório?
- [ ] Para `ai-byok-credential`: ação `revoke` **sem** gate de perfil (comparar com código local L83–85) — **só** por diff manual ou teste autorizado em fase futura

**Presença no Dashboard ≠ código atualizado** (instrução IA-A.3.1).

---

## 6. Etapa D — Secret `AI_CREDENTIALS_ENCRYPTION_KEY`

| Resultado | **Não verificável** nesta fase |
|-----------|-------------------------------|

Checklist humano (Dashboard → Project Settings → Edge Functions → Secrets):

- [ ] Nome `AI_CREDENTIALS_ENCRYPTION_KEY` aparece? (**Presente** / **Ausente** — sem copiar valor)

Documentação local: `env.example` L90–92.

---

## 7. Etapa E — Comparação migrations local vs Hosted

Legenda: **CH** confirmada | **PH** parcial | **NF** não encontrada | **NV** não verificável | **DV** divergente

| Migration | Objetos-chave | Classificação Hosted |
|-----------|---------------|----------------------|
| **030** | `user_ai_credentials`, `get_ai_credential_status` | **NV** (A21 histórico: **NF** no projeto da época) |
| **031** | rate tables, consume/release | **NV** (A21: **NF**) |
| **050** | consent tables, assert access, profile gate | **NV** |
| **051** | BYOK em consume, profile_only, REVOKE gate | **NV** |
| **052** | opt-out sem gate aluno | **NV** |

### Riscos de estado parcial (para validar com B7–B9 após SQL)

| Risco | Indicador SQL |
|-------|----------------|
| 050 sem 051 | `ai_proxy_rate_limit_consume` sem `byok_upsert` / `v_byok` |
| 051 sem 052 | `set_student_ai_individual_consent` com gate antes de **todo** opt-out |
| Edges antigas sem 050 | Funções existem mas app depende de gates inexistentes |

---

## 8. Etapa F — Instruções para o responsável

### F.1 Confirmar staging (antes de qualquer SQL)

1. Abrir Supabase Dashboard → projeto **dedicado a staging** (ref **diferente** de `dbugchiwqwnrnnnsszel`, salvo decisão formal documentada).
2. Preencher `docs/FASE_023_STAGING_IDENTIFICATION.md` §1 (nome, ref, URL, data, responsável).
3. Anexar evidência (captura com **ref visível**, sem chaves).

### F.2 Executar SQL READ-ONLY

1. Abrir SQL Editor **no projeto staging confirmado**.
2. Usar `docs/sql/FASE_IA_A31_STAGING_READONLY.sql` — **um bloco por vez**.
3. Exportar resultados (CSV ou captura) **sem** dados de usuários reais se possível; blocos B11 opcionais são agregados.

### F.3 Edge Functions e secret

1. Edge Functions: listar `ai-proxy`, `ai-byok-credential` + datas.
2. Secrets: registrar apenas **Presente/Ausente** para `AI_CREDENTIALS_ENCRYPTION_KEY`.

### F.4 Compartilhar com o time / Cursor (fase futura)

Colar no ticket ou anexo sanitizado:

- Project ref staging (não anon/service_role).
- Tabelas `table_exists` (B1).
- RPCs `function_exists` (B3).
- Resultado B7–B9 (heurísticas 051/052).
- Edge + secret checklists.

**Não enviar:** tokens, service_role, connection strings, conteúdo de `.env`.

---

## 9. Inventário local (referência — CONFIRMADO NO REPOSITÓRIO)

Código alinhado à matriz IA-A.2.9: gates em `ai-proxy` / `ai-byok-credential`; teardown **052** + revoke sem profile gate; `studentAiConsentService.knowledge`.

Ordem migrations: `030 → 031 → 050 → 051 → 052` (`MIGRATIONS_BILLING_ORDER.md` índices 43–45).

---

## 10. Achados classificados

| ID | Achado | Sev. | Status | Evidência |
|----|--------|------|--------|-----------|
| A31-P1-01 | Staging Supabase não identificado | P1 | Aberto | REPO — FASE_023 |
| A31-P1-02 | Inventário Hosted BYOK não executado | P1 | Bloqueado por A31-P1-01 | NV |
| A31-P2-01 | CLI local aponta ref de produção (`supabase/.temp/project-ref`) | P2 | Risco operacional | REPO |
| A31-P2-02 | Ref legado `naywfhxyjlfzqhmcklzd` sem finalidade confirmada | P2 | Pendente humano | REPO |
| A31-P3-01 | `.env.local` existe no workspace (não inspecionado) | P3 | Não usar como prova de staging | INFO |
| A31-INFO-01 | A2.1: 030/031 ausentes em projeto consultado então | INFO | Histórico | SQL EDITOR 2025-12-07 |

**P0:** nenhum (sem evidência de exposição nesta fase).

---

## 11. Pendências para encerrar IA-A.3.1

1. Registro formal do **project ref de staging** (≠ produção, salvo exceção aprovada por escrito).
2. Execução de `FASE_IA_A31_STAGING_READONLY.sql` no projeto correto.
3. Checklist Edge Functions + secret (sim/não).
4. Atualização deste relatório ou anexo **IA-A.3.1-resultados** com tabelas preenchidas (fase humana).

---

## 12. Verificação final (IA-A.3.1)

| Afirmação | OK |
|-----------|-----|
| Nenhuma migration aplicada | Sim |
| Nenhum DDL/DML remoto | Sim |
| Nenhum deploy de Edge | Sim |
| Nenhum secret alterado ou exibido | Sim |
| Nenhuma chamada Gemini | Sim |
| Nenhum dado de usuário modificado | Sim |
| Nenhum commit/push | Sim |
| Nenhum arquivo funcional alterado | Sim |
| Somente relatório + SQL READ-ONLY criados | Sim |

---

## 13. Próxima etapa (aguardar responsável)

1. Completar identificação staging (F023 §1).
2. Colar resultados SQL sanitizados.
3. Somente então: **IA-A.3.2** (ou equivalente) para interpretar evidências e decidir se apply `030–052` + deploy em staging está autorizado.

**Esta fase não autoriza** apply, deploy, secrets ou testes com Gemini.

---

*Fase IA-A.3.1 encerrada em modo preparatório + bloqueio operacional.*