# FASE IA-A.3.3 — Inventário e validação estrutural do Supabase Staging

**Data:** 2025-12-08 (UTC-3)  
**Modo:** READ-ONLY (repositório + preparação SQL/Dashboard)  
**Base:** IA-A.3.1, IA-A.3.2, `FASE_023_STAGING_IDENTIFICATION.md`  
**Produção (fora de escopo):** `dbugchiwqwnrnnnsszel`

**Artefatos desta fase:** este relatório + `docs/sql/FASE_IA_A33_STAGING_READONLY.sql` (complemento ao A31).  
**Não alterados:** relatórios A31/A32, código funcional.

---

## J. Veredito final

| Critério | Classificação | Motivo |
|----------|---------------|--------|
| **E — BLOQUEADO** | **APLICÁVEL** | Etapa Zero falhou: Seção 1 de `FASE_023` **não preenchida** |
| **A — Identidade** | **NÃO CONFIRMADO** | Nenhum Project Ref de staging registrado |
| **B — Isolamento local** | **DIVERGENTE / PERIGOSO** | `supabase/.temp/project-ref` ainda = produção |
| **C — Greenfield Hosted** | **NÃO VERIFICÁVEL** | Nenhum SQL executado; identidade staging ausente |
| **D — Estrutura parcial** | **NÃO APLICÁVEL** | Sem evidência Hosted |

**Veredito global: BLOQUEADO (E).**

Conforme instrução IA-A.3.3: **a fase foi interrompida na Etapa Zero.** Não se utilizou `.env`, credenciais ou arquivos temporários para “descobrir” staging.

**Esta fase não autoriza** apply de migrations nem implantação BYOK.

---

## A. Identificação do projeto staging

| Campo exigido (F023 §1) | Status | Evidência |
|-------------------------|--------|-----------|
| Nome do projeto staging | **AUSENTE** | `FASE_023_STAGING_IDENTIFICATION.md` L29 — `_Pendente_` |
| Organização Supabase | **AUSENTE** | L30 |
| Project Ref oficial | **AUSENTE** | L31 |
| URL do projeto | **AUSENTE** | L32 |
| Responsável + data | **AUSENTE** | L33–34 |
| Evidência da identificação | **AUSENTE** | L35 |
| Independência da produção (ref ≠ prod) | **AUSENTE** | L36 |

| Classificação F023 (L11–15) | **STAGING NÃO IDENTIFICADO** ☑ |

**Produção documentada (referência apenas):**

| Campo | Valor | Status |
|-------|-------|--------|
| Project Ref | `dbugchiwqwnrnnnsszel` | **CONFIRMADO** (F023 §1b) |
| URL | `https://dbugchiwqwnrnnnsszel.supabase.co` | **CONFIRMADO** (F023 §1b) |

---

## B. Comparação produção × staging

| Dimensão | Produção | Staging |
|----------|----------|---------|
| Project Ref | `dbugchiwqwnrnnnsszel` | **NÃO CONFIRMADO** |
| Registrado em F023 §1 | N/A (§1b) | **NÃO** |
| Uso nesta fase | **Proibido** | **Não identificado** |
| Inventário SQL Hosted | **Não executado** | **Não executado** |

---

## C. Auditoria de referências locais (isolamento)

**Método:** inspeção de arquivos versionados; **sem** leitura de `.env` / `.env.local`.

| Referência | Classificação | Nota |
|------------|---------------|------|
| `supabase/.temp/project-ref` | **Produção — potencialmente perigosa** | Conteúdo: ref `dbugchiwqwnrnnnsszel` (metadado CLI; **não alterado** nesta fase) |
| `env.example` `VITE_SUPABASE_*` | **Genérica** | Placeholder `seu-projeto` |
| `services/supabaseService.ts` | **Genérica** | Lê env em runtime; sem ref fixo |
| `vercel.json` | **Genérica** | Sem URL Supabase |
| `supabase/config.toml` | **Ausente** | Sem link versionado |
| Docs/scripts com URL `dbugchiwqwnrnnnsszel` | **Produção** | Amostra: webhooks Cakto, `COMANDOS_EXECUTAR.md`, vários `docs/` |
| Ref legado `naywfhxyjlfzqhmcklzd` | **Desconhecida** | F023 §2 — finalidade pendente |
| `.env.local.backup` (repo) | **Produção — potencialmente perigosa** | Citado em F023 C4 como host prod; **não lido** nesta fase |
| Variável `VITE_SUPABASE_URL_STAGING` | **NÃO APLICÁVEL** | Não existe no repo; um par env por build |

**Isolamento (critério B):** **NÃO CONFIRMADO** para staging (inexistente no registro).  
**Risco operacional:** **CONFIRMADO** — desenvolvedor com CLI linkado à produção via `.temp/project-ref`.

---

## D. Estado estrutural esperado e consultas preparadas

### D.1 Projeto staging recém-criado (hipótese greenfield)

Após criação **sem** restore de backup prod, espera-se **tipicamente**:

- Schema `public` com poucas ou nenhuma tabela de aplicação FitCoach.
- **Ausência** de tabelas BYOK até apply autorizado das migrations **030–052**.
- Possíveis objetos padrão Supabase — validar via **C2/C3** (A33), não inferir só pela ausência de BYOK.

**Não declarar GREENFIELD** só porque BYOK não existe; usar **C2**, **C10** e inventário **C3**.

### D.2 Lacunas do A31 (cobertas pelo A33)

| Requisito IA-A.3.3 §4 | A31 | A33 |
|------------------------|-----|-----|
| Tabelas BYOK + RLS, RPCs, grants, policies | B1–B6, B3b | — |
| Schemas | — | **C1** |
| Inventário tabelas public | parcial (5 tabelas) | **C2, C3** |
| Views | — | **C4** |
| Triggers | — | **C5** |
| Índices BYOK | — | **C7** |
| Constraints BYOK | — | **C8** |
| Checklist 030–052 | B1, B3, B10 | **C9** |
| Marcadores app / cópia prod | — | **C10** |
| Grants agregados anon/auth/service | B5 | **C11** |

**Ordem recomendada (após desbloqueio):** C0 → C1–C3 → C9 → C10 (greenfield?) → blocos **A31** → C7–C8, B6–B9.

### D.3 Revisão A31

| Bloco | Avaliação |
|-------|-----------|
| A0–B11 | **CONFIRMADO** READ-ONLY; usa `LEFT JOIN` / `EXISTS` onde aplicável |
| B7–B8 | Leem `pg_get_functiondef` — **sem executar** RPC; retorno vazio se função inexistente |
| B11 | Comentado — OK |

Nenhuma correção obrigatória no A31; A33 **complementa** sem substituir.

---

## E. Matriz tabelas, RPCs, RLS e grants (Hosted)

**Fonte Hosted:** **NÃO VERIFICÁVEL** (fase bloqueada; SQL não executado).

| Objeto | Existência Hosted | RLS | Policies | Grants | Assinatura / SD |
|--------|-------------------|-----|----------|--------|-----------------|
| `user_ai_credentials` | NV | NV | NV | NV | NV |
| `ai_proxy_rate_buckets` | NV | NV | NV | NV | NV |
| `ai_proxy_inflight` | NV | NV | NV | NV | NV |
| `student_ai_individual_consent` | NV | NV | NV | NV | NV |
| `student_ai_individual_consent_events` | NV | NV | NV | NV | NV |
| `get_ai_credential_status` | NV | — | NV | NV | NV |
| `get_student_ai_individual_consent_status` | NV | — | NV | NV | NV |
| `set_student_ai_individual_consent` | NV | — | NV | NV | NV |
| `assert_student_ai_individual_access` | NV | — | NV | NV | NV |
| `assert_student_ai_individual_profile_only` | NV | — | NV | NV | NV |
| `_student_ai_individual_profile_gate` | NV | — | NV | NV | NV |
| `ai_proxy_rate_limit_consume` / `release` | NV | — | NV | NV | NV |

**Legenda:** NV = **NÃO VERIFICÁVEL**.

**Comparação com repo local (migrations 030→052):** arquivos **CONFIRMADOS** no repositório; aplicação no staging **NÃO CONFIRMADA** (e proibida inferir via `schema_migrations`).

---

## F. Edge Functions e secrets (Dashboard — manual)

Preencher **somente após** identidade staging em F023 §1 e execução no projeto correto.

| Item | Resultado |
|------|-----------|
| Nome + Project Ref no Dashboard | **NÃO VERIFICÁVEL** |
| URL exibida | **NÃO VERIFICÁVEL** |
| Região | **NÃO VERIFICÁVEL** |
| Estado do banco (visual) | **NÃO VERIFICÁVEL** |
| Edge Function `ai-proxy` | **NÃO VERIFICÁVEL** |
| Edge Function `ai-byok-credential` | **NÃO VERIFICÁVEL** |
| Secret `AI_CREDENTIALS_ENCRYPTION_KEY` | **NÃO VERIFICÁVEL** (presente/ausente apenas) |

### Checklist para o responsável (copiar quando staging existir)

- [ ] Dashboard → Settings → General: **ref** = valor em F023 §1 e **≠** `dbugchiwqwnrnnnsszel`
- [ ] SQL Editor: blocos `FASE_IA_A33_STAGING_READONLY.sql` + `FASE_IA_A31_STAGING_READONLY.sql`
- [ ] Edge Functions: listar slugs e datas (sem deploy nesta fase)
- [ ] Secrets: marcar **Presente** / **Ausente** para `AI_CREDENTIALS_ENCRYPTION_KEY` — **sem valor**
- [ ] Anexar resultados sanitizados (CSV/captura sem chaves) para **reabrir** IA-A.3.3 ou IA-A.3.4

---

## G. Divergências encontradas

| ID | Divergência | Severidade | Tipo evidência |
|----|-------------|------------|----------------|
| A33-P0-01 | Staging não documentado em F023 §1 com fase A3.3 em andamento | P0 | REPO |
| A33-P1-01 | `supabase/.temp/project-ref` aponta produção | P1 | REPO |
| A33-P2-01 | Gate A (F023-B.3.3) reprovado | P2 | REPO |
| A33-INFO-01 | SQL A31+A33 prontos; Hosted sem leitura | INFO | REPO |

---

## H. Pendências do responsável

1. **Preencher integralmente** `docs/FASE_023_STAGING_IDENTIFICATION.md` **Seção 1** (nome, ref, URL, evidência, confirmação ≠ prod).
2. Atualizar classificação para **STAGING IDENTIFICADO** somente quando §1 completo.
3. Executar SQL A33 + A31 no SQL Editor do **projeto staging confirmado**.
4. Preencher checklist §F e anexar resultados.
5. (Recomendado, fase futura) Após link CLI ao staging: documentar ref; **não** commitar secrets — opcional atualizar governança sobre `.temp/` (fora do escopo A3.3).

---

## I. Próxima fase recomendada

| Ordem | Fase | Pré-requisito |
|-------|------|----------------|
| 1 | Completar F023 §1 + evidência | Humano |
| 2 | **IA-A.3.3 (reexecução)** ou **IA-A.3.4** com resultados SQL sanitizados | Ref confirmado + C9/C10 |
| 3 | GO formal apply migrations (pacote definido) | Greenfield confirmado ou gap documentado |
| 4 | IA-A.3.x exec: migrations 030–052 + secrets + deploy Edges | Autorização explícita separada |

Até §1 preenchida: **permanece BLOQUEADO**.

---

## 10. Declaração final obrigatória (IA-A.3.3)

| Afirmação | Cumprida |
|-----------|----------|
| Nenhum SQL executado no Hosted | **Sim** |
| Nenhuma migration aplicada | **Sim** |
| Nenhuma tabela criada | **Sim** |
| Nenhuma Edge Function implantada | **Sim** |
| Nenhum secret alterado | **Sim** |
| Nenhum dado de produção copiado | **Sim** |
| Nenhuma chamada real à Gemini | **Sim** |
| Nenhum código funcional alterado | **Sim** |
| Nenhum commit ou push | **Sim** |
| `supabase/.temp/project-ref` não modificado | **Sim** |
| `.env` / `.env.local` não lidos | **Sim** |
| Somente artefatos A33 autorizados criados | **Sim** |

---

*Fase IA-A.3.3 encerrada em **BLOQUEADO (E)** — aguardar identificação formal do staging em F023 §1.*