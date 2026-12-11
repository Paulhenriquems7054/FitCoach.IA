# FASE 023-C.2.0 — Auditoria de viabilidade do Supabase Local

**Projeto:** FitCoach.IA  
**Data:** 2025-11-24  
**Modo:** READ-ONLY (diagnóstico local; sem Hosted, sem apply, sem instalação, sem Docker start).  
**Escopo:** migrations cupom **020a**, **020b**, **021** e homologação isolada.  
**Produção:** `dbugchiwqwnrnnnsszel` — **não utilizado** nesta fase (bloqueio C1.3).

---

## 1. Resumo executivo

| Item | Conclusão |
|------|-----------|
| Docker Desktop (CLI) | **Instalado** (v29.6.1); **Engine parado** — API indisponível |
| Supabase CLI | **Instalado** (v2.109.1) |
| `supabase/config.toml` | **Ausente** no repositório |
| PostgreSQL nativo | **Instalado** — client **18.4**; serviços **16** e **18** ativos em **5432** |
| Harness 023-B.3 | **Presente** (`supabase/tests/coupon_023b3_*`) — evidência prévia de testes em PG isolado |
| Staging Hosted | **Indisponível** (C1.3) |
| **Classificação final (C2.0)** | **VIÁVEL COM AJUSTES** |

**Interpretação:** Supabase Local é **tecnicamente realizável** nesta máquina após **iniciar o Docker**, **gerar configuração local** (`supabase init` ou equivalente em fase futura) e **aplicar a cadeia de migrations** (não só 020a–021). **Hoje**, o ambiente **não está pronto** para `supabase start` sem ações operacionais proibidas nesta fase. O **PostgreSQL isolado com harness** já oferece cobertura **SQL/transacional** com `auth.uid()` **simulado**; **não** substitui JWT/GoTrue/PostgREST reais.

**Autorização de apply em produção ou Hosted:** **nenhuma**.

---

## 2. Ambiente Windows

| Atributo | Valor observado |
|----------|-----------------|
| SO | Microsoft Windows 11 Home (build **26100**) |
| RAM (aprox.) | **~32 GB** |
| Disco | Unidades com espaço livre (ex.: C: ~109 GB, D: ~55 GB — projeto em `D:\FitCoach.IA-main`) |
| Shell de diagnóstico | PowerShell (sessão do agente) |

---

## 3. Docker

| Verificação | Resultado |
|-------------|-----------|
| Binário no PATH | `C:\Program Files\Docker\Docker\resources\bin\docker.exe` |
| Versão CLI | **29.6.1** (build 8900f1d) |
| Contexto ativo | **desktop-linux** (padrão Docker Desktop) |
| Contextos listados | `default`, `desktop-linux` (*) |
| **Docker Engine / daemon** | **Não acessível** — erro ao conectar em `npipe:////./pipe/dockerDesktopLinuxEngine` (pipe inexistente / Desktop não em execução) |
| `docker info` (Server) | **Falha** — mesma mensagem de API indisponível |
| `docker ps -a` | **Não executado com sucesso** (depende do daemon) |
| Containers Supabase | **Não listados** (daemon off). `supabase status` referenciou nome esperado `supabase_db_FitCoach.IA-main` — sugere **tentativa anterior** de stack local neste diretório, sem confirmação de containers atuais |
| Portas típicas Supabase (54321, 54322, …) | **Nenhuma em LISTEN** nesta medição |
| Ação nesta fase | **Não** foi iniciado Docker Desktop nem containers |

**Limitação do diagnóstico:** com o engine parado, não foi possível inspecionar imagens, volumes, consumo de CPU/RAM do Docker ou containers legados.

---

## 4. Supabase CLI

| Verificação | Resultado |
|-------------|-----------|
| Binários | `scoop\shims\supabase.exe` e `npm\supabase` (múltiplos no PATH) |
| Versão | **2.109.1** |
| `supabase/config.toml` | **MISSING** |
| `supabase status` (sem start) | **Exit 1** — falha ao inspecionar saúde do container: não conecta ao Docker API (`dockerDesktopLinuxEngine`) |
| Ações proibidas respeitadas | **Sem** `init`, `start`, `link`, `db push` |

### Estrutura `supabase/` (resumo)

| Área | Conteúdo relevante |
|------|---------------------|
| `migrations/` | **24** arquivos SQL versionados (`001` … `019`, `020a`/`020b`, `021`, baselines `009b`/`012b`, etc.) |
| `functions/` | Edge Functions (Cakto, Stripe, checkout, …) — útil para homologação **completa** local, mas fora do escopo mínimo das migrations cupom |
| `tests/` | Harness cupom 023-B.3 + scripts PowerShell |
| `.temp/` | Metadados CLI (versões postgres/gotrue/rest) — **não inspecionado** para não expor refs sensíveis |
| Raiz `supabase/` | Muitos SQL/MD legados de operação manual — distintos de `migrations/` oficiais |

**Compatibilidade aparente:** o repositório segue o layout esperado para CLI, mas **sem `config.toml` o projeto não está inicializado** para stack local padrão. A CLI ainda tenta correlacionar o stack ao nome da pasta do projeto (`FitCoach.IA-main`).

---

## 5. PostgreSQL

| Verificação | Resultado |
|-------------|-----------|
| Client `psql` | **PostgreSQL 18.4** — `C:\Program Files\PostgreSQL\18\bin\psql.exe` |
| Serviços Windows | `postgresql-x64-16` **Running**; `postgresql-x64-18` **Running**; outro serviço `PontoWebDeskPostgreSQL` **Running** |
| Porta | **5432** em `0.0.0.0` e `[::]` (PID 5316) |
| Portas Supabase local | **Não** em escuta (54321–54327, etc.) |
| Bancos FitCoach | **Não enumerados** nesta fase (evitar prompts de senha / mutação; runner 023-B.3 usa DB dedicado `fitcoach_coupon_test_023b3` quando executado) |

**Conflito potencial:** PG nativo ocupa **5432**; stack Supabase Local costuma usar **54322** para Postgres interno — **não há conflito direto** observado nas portas Supabase, mas **dois motores PG** na máquina aumentam complexidade operacional.

**Harness existente:** `supabase/tests/run_coupon_023b3_pg_tests.ps1` cria DB temporário, aplica bootstrap mínimo + 020a/020b/021 e testes de integração/concorrência (fase B3 — fora do escopo de reexecução em C2.0).

---

## 6. Estrutura local do projeto (relevante à homologação cupom)

| Componente | Estado |
|------------|--------|
| Migrations cupom | `020a`, `020b`, `021` presentes e alinhadas à Fase 023-B.3 |
| Dependências de billing | `validate_and_apply_coupon` usa GUCs `app.trusted_billing_mutation` / `app.billing_trusted_uid` — exigem trigger **`protect_users_billing_columns`** (migration **019** ou bootstrap de teste) |
| Baselines cupom | Tabelas `coupons`, `user_coupon_links`, apply legado (ex. **012** / scripts baseline) |
| Frontend | `preview_coupon_code`, `validate_and_apply_coupon` via RPC (sem apply Hosted nesta fase) |
| Staging Hosted | Bloqueado — ver `FASE_023_C1_3_BLOQUEIO_PRODUCAO.md` |
| Gate A | Reprovado — staging distinto inexistente |

**Cadeia realista para Supabase Local:** não basta aplicar só 020a–021; é necessário **baseline coerente** (cupons + `users` + billing triggers + RPCs referenciadas em 021) conforme `docs/MIGRATIONS_BILLING_ORDER.md`.

---

## 7. Compatibilidade das migrations (inspeção estática)

### 020a — `preview_coupon_code`, shim `check_coupon_payment_access`

| Aspecto | Detalhe |
|---------|---------|
| Auth | **Sem** `auth.uid()` |
| Roles | `GRANT EXECUTE` para **`anon`**, **`authenticated`** em preview e shim |
| Extensões | **Nenhuma** `CREATE EXTENSION` no arquivo |
| Tabelas | Depende de `coupons`, `user_coupon_links`; adiciona constraint `unique_user_coupon_link` |
| RLS | **Não** altera RLS (020a é aditiva) |
| Supabase Local | **Compatível** se roles Supabase existirem (padrão local) e baseline presente |

### 020b — `validate_and_apply_coupon` transacional

| Aspecto | Detalhe |
|---------|---------|
| Auth | **`caller UUID := auth.uid()`** — exige JWT/claim `sub` no contexto Supabase real |
| Roles | **`authenticated`** apenas; revoga `anon` e `service_role` |
| Triggers | Remove `trigger_increment/decrement_coupon_usage` e funções legadas |
| Billing | `UPDATE users` com GUCs trusted — depende de trigger **019** em ambiente real |
| Extensões | Nenhuma no arquivo |
| Harness | Bootstrap define `auth.uid()` via `request.jwt.claim.sub` — **simulação** |
| Supabase Local | **Compatível** com GoTrue + role `authenticated`; testes reais exigem usuário logado |

### 021 — RLS e privilégios

| Aspecto | Detalhe |
|---------|---------|
| RLS | `ENABLE ROW LEVEL SECURITY` em `coupons` e `user_coupon_links`; **sem policies públicas** |
| Acesso cliente | `REVOKE ALL` para `anon`/`authenticated` nas tabelas — acesso só via RPC **SECURITY DEFINER** |
| Roles | Revisão de grants em RPCs billing (`activate_b2b_code`, `apply_paid_recharge`, `service_role`, etc.) — blocos condicionais `IF EXISTS` |
| FORCE RLS | **Explicitamente não** habilitado (comentário no arquivo) |
| Supabase Local | Compatível; validação completa exige PostgREST + JWT para confirmar que cliente **não** faz SELECT direto |

### Limitações do harness PostgreSQL atual (vs Supabase Local)

| Capacidade | Harness PG isolado | Supabase Local | Staging Hosted |
|------------|-------------------|----------------|--------------|
| SQL / transações / concorrência | **Alto** (já usado em 023-B.3) | **Alto** (com stack completa) | **Alto** |
| `auth.uid()` | **Simulado** (`set_config` / claim) | **Real** (GoTrue JWT) | **Real** |
| Roles `anon` / `authenticated` / `service_role` | **Criados no bootstrap** | **Nativos** | **Nativos** |
| PostgREST / API `.rpc()` | **Não** | **Sim** | **Sim** |
| RLS como o app vê | **Parcial** (sem API) | **Mais fiel** | **Referência** |
| Edge Functions + webhooks | **Não** | **Possível** (local) | **Completo** |
| Paridade com produção | **Baixa–média** | **Média–alta** | **Alta** (se staging dedicado) |

---

## 8. Matriz comparativa das alternativas

### A — Supabase Local com Docker Desktop

| Dimensão | Avaliação |
|----------|-----------|
| **Já disponível** | Docker CLI 29.6.1; Supabase CLI 2.109.1; pasta `supabase/migrations/`; possível stack anterior (`supabase_db_FitCoach.IA-main` no erro de status) |
| **Faltando** | Docker **Engine em execução**; **`config.toml`**; fase futura de `supabase init`/`start`; apply ordenado **001→019→020a→020b→021** (ou seed staging-like); `.env.local` apontando para local (fase futura, não C2.0) |
| **Limitações** | Carga de containers (RAM ~32 GB ok); tempo de bootstrap; paridade Auth/RLS ainda não validada neste ambiente |
| **Riscos** | Esquecer baseline e aplicar só 020a–021; janela 020a+FE sem 020b; confundir credenciais local vs produção (mitigar com C1.3) |
| **Esforço estimado** | **Médio** (4–8 h operação inicial + 1–2 dias para smoke app/E2E) |
| **Auth / JWT / RLS reais** | **Sim** — principal vantagem vs harness |

### B — PostgreSQL nativo com harness isolado

| Dimensão | Avaliação |
|----------|-----------|
| **Já disponível** | PG 16/18 rodando; `psql` 18.4; scripts `coupon_023b3_*` e bootstrap com `auth.uid()` stub |
| **Faltando** | Para ampliar escopo: seed de migrations 010–019 no mesmo DB; testes via PostgREST ausentes |
| **Limitações** | **Sem** JWT/GoTrue real; **sem** validação de `.rpc()` do cliente React sem mocks |
| **Riscos** | Falso positivo em RLS/grants; drift entre bootstrap e migrations reais |
| **Esforço estimado** | **Baixo** para regressão SQL (já feito em B3); **médio** se replicar baseline completo |
| **Auth / JWT / RLS reais** | **Não** — apenas simulação controlada |

### C — Outro PostgreSQL / Supabase Hosted isolado

| Dimensão | Avaliação |
|----------|-----------|
| **Já disponível** | Documentação de processo (gates B3.2/B3.3); pacote SQL pronto |
| **Faltando** | **Novo** Project Ref ≠ `dbugchiwqwnrnnnsszel`; aprovação Gate A; GO humano |
| **Limitações** | Depende de cota/plano Supabase ou infra própria |
| **Riscos** | Baixo se isolado; **alto** se usar produção (bloqueado C1.3) |
| **Esforço estimado** | **Médio–alto** (provisioning + consultas read-only + apply autorizado) |
| **Auth / JWT / RLS reais** | **Sim** (Hosted staging) |

---

## 9. Bloqueios encontrados

| ID | Bloqueio | Impacto |
|----|----------|---------|
| B1 | Docker Engine **parado** | Impossível validar ou subir stack Supabase Local nesta fase |
| B2 | **`config.toml` ausente** | Projeto não inicializado para CLI local padrão |
| B3 | **Staging Hosted inexistente** (C1.3) | Não há homologação remota autorizada |
| B4 | **Cadeia de migrations longa** | 020a–021 não são autocontidas |
| B5 | **PG nativo em 5432** | Gestão de múltiplas instâncias; Supabase Local usa outras portas — atenção operacional |
| B6 | Regras C2.0 | **Proibido** iniciar Docker, `init`, apply — diagnóstico incompleto em runtime |

---

## 10. Recomendação técnica

1. **Curto prazo (sem Hosted):** continuar **Alternativa B** para regressão **SQL**, transações, concorrência e grants — já alinhado ao harness 023-B.3.
2. **Médio prazo (homologação fiel):** **Alternativa A** após fase operacional dedicada: iniciar Docker Desktop, `supabase init` + `supabase start` (fora de READ-ONLY), aplicar migrations na ordem oficial, smoke com app apontando para URL local.
3. **Pré-produção:** **Alternativa C** quando existir staging com ref distinto e Gate A aprovado — única via para paridade total com Edge/webhooks sem tocar produção.

**Não recomendado:** usar `dbugchiwqwnrnnnsszel` como “staging local na nuvem”.

---

## 11. Próxima etapa sugerida

| Etapa | Descrição | Pré-requisito |
|-------|-----------|----------------|
| **023-C.2.1** (proposta) | Subir Docker + gerar `config.toml` + `supabase start`; validar health; **sem** link a produção | Aprovação explícita; fora de READ-ONLY |
| **023-C.2.2** (proposta) | Apply local controlado 009b/012…019 → 020a → 020b → smoke → 021 | Stack local healthy |
| **Paralelo** | Manter gate A bloqueado até staging Hosted OU aceitar staging **local** como substituto documentado (decisão Produto/Ops) | Registro em `FASE_023_STAGING_IDENTIFICATION.md` |

---

## 12. Classificação final (C2.0)

### **VIÁVEL COM AJUSTES**

Componentes principais (**Docker CLI**, **Supabase CLI**, **PostgreSQL**, migrations e harness) **existem**, porém o **Docker Engine está parado**, falta **`config.toml`**, e a **homologação completa** exige cadeia de migrations e fase operacional subsequente. **PostgreSQL isolado** permanece **viável com limitações** para testes já executados em 023-B.3.

**Nenhuma autorização** de apply em produção ou Hosted.

---

## Apêndice A — Comandos executados (somente diagnóstico)

| Comando / ação | Propósito |
|----------------|-----------|
| `where docker` / `docker --version` | Presença e versão Docker CLI |
| `docker info` (parcial) | Estado do Engine (falhou no Server) |
| `docker context ls` / `docker context show` | Contextos Docker |
| `docker ps -a` (tentativa) | Containers (falhou — daemon off) |
| `where supabase` / `supabase --version` | Supabase CLI |
| `Test-Path supabase/config.toml` | Config local |
| `supabase status` | Health stack (falhou — Docker API) |
| `where psql` / `psql --version` | Client PostgreSQL |
| `Get-Service *postgres*` | Serviços PG Windows |
| `netstat` (5432, portas Supabase) | Portas em escuta |
| `Get-PSDrive` / `Get-CimInstance Win32_*` | Disco, SO, RAM |
| `where.exe docker/supabase/psql` | Caminhos absolutos |

**Não executados (proibidos):** `supabase init`, `start`, `link`, `db push`; SQL remoto; alteração `.env`; Docker Desktop start; install/uninstall.

---

## Apêndice B — Arquivos consultados ou criados

| Arquivo | Ação |
|---------|------|
| `docs/FASE_023_C2_0_AUDITORIA_AMBIENTE_LOCAL.md` | **Criado** (este relatório) |
| `supabase/migrations/020a_coupon_preview_additive.sql` | Leitura |
| `supabase/migrations/020b_coupon_apply_transactional_consolidation.sql` | Leitura |
| `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql` | Leitura |
| `supabase/tests/coupon_023b3_bootstrap.sql` | Leitura (trecho) |
| `supabase/tests/run_coupon_023b3_pg_tests.ps1` | Leitura (trecho) |
| `supabase/INSTALL_WINDOWS.md` | Leitura (trecho) |
| `docs/FASE_023_C1_3_BLOQUEIO_PRODUCAO.md` | Leitura (trecho) |
| Listagem glob `supabase/**` | Inventário estrutural |