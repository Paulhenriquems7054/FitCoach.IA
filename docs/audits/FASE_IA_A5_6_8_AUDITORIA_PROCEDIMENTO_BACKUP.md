# IA-A.5.6.8 — Auditoria do procedimento de backup e preparação de nova proteção

**Data auditoria:** 2026-12-15  
**Projeto Supabase:** `dbugchiwqwnrnnnsszel`  
**Artefato analisado:** `D:\Backup banco de dados do fitcoach\backup_supabase.sql` (SHA-256: `E2254C6C…F0FC8`, 972 048 bytes — ver 5.6.6)  
**Modo:** READ-ONLY local — **nenhum** Hosted, SQL remoto, novo backup, restore, alteração de código/migrations/deploy/commit/push.

**Confirmação:** nenhuma operação remota nem alteração de banco foi realizada nesta fase.

---

## 1. Evidências do procedimento anterior

### 1.1 Inventário local (scripts e pasta)

| Local | Resultado |
|-------|-----------|
| `D:\Backup banco de dados do fitcoach\` | **Somente** `backup_supabase.sql` — **sem** `.ps1`, `.bat`, `.cmd`, log ou manifest |
| Repositório `FitCoach.IA-main` | **Sem** script dedicado de backup Supabase; cópia opcional `backup_supabase.sql` na raiz (mesmo tamanho — 5.6.6) |
| `scripts/backups/dev-init-20251214/` | Scripts de **dev local** (porta 3000) — **não** relacionados ao dump Hosted |
| Documentação operacional | `FASE_IA_A6_RUNBOOK_APPLY_BYOK_HOSTED.md` §1: “painel ou `pg_dump` do schema `public`” — **genérico**, sem comando registrado |
| Mensagem usuário (5.6.6) | Backup “gerado pelo PowerShell” — **consistente** com histórico interativo, não com script versionado |

### 1.2 Registro de execução (histórico PowerShell)

**Fonte:** `ConsoleHost_history.txt` (PSReadLine), correlacionado ao carimbo do arquivo (**2026-12-14 ~13:13–13:14**) e a `pg_dump 18.4` no cabeçalho do SQL.

**Fatos:**

1. Várias tentativas **inválidas** de `pg_dump` com host HTTP (`https://supabase.com`) — **não** produzem dump Postgres válido; seguidas de `dir backup_supabase.sql`.
2. Comando **estruturalmente plausível** e alinhado ao artefato (plain SQL, PG 17.12, ferramenta 18.4):
   ```text
   pg_dump "<URI postgresql://postgres.<project-ref>:<REDACTED>@aws-1-us-east-2.pooler.supabase.com:5432/postgres>" \
     --clean --if-exists --no-owner --no-privileges \
     -f backup_supabase.sql
   ```
   *(URI completa e senha **omitidas** — estavam em texto claro no histórico; ver §7 segurança.)*
3. Tentativa adjacente: `npx supabase db dump --db-url "<mesma URI pooler>" -f backup_supabase.sql` — **sem** evidência no arquivo de qual comando “venceu”; o cabeçalho aponta para **`pg_dump`**, não CLI Supabase.
4. Após o dump, o histórico na mesma sessão inclui `supabase link`, deploy de `ai-byok-credential` / `ai-proxy` — **ordem sugestiva:** backup **antes** do apply BYOK (coerente com 5.6.7).

### 1.3 Ferramentas locais (esta máquina, agora)

| Ferramenta | Caminho / versão |
|------------|------------------|
| `pg_dump` | `C:\Program Files\PostgreSQL\18\bin\pg_dump.exe` — **18.4** |
| `pg_restore` | `C:\Program Files\PostgreSQL\18\bin\pg_restore.exe` — **18.4** |

**Nota:** versão do dump (18.4 → servidor 17.12) coincide com instalação local PG 18.

---

## 2. Comando original (segredos ocultos) e análise de flags

### 2.1 Comando reconstruído (evidência histórico + cabeçalho SQL)

```powershell
# Execução manual — NÃO repetir com senha em linha de comando; usar variável de ambiente ou .pgpass.
# Projeto: dbugchiwqwnrnnnsszel

pg_dump "postgresql://postgres.dbugchiwqwnrnnnsszel:***@aws-1-us-east-2.pooler.supabase.com:5432/postgres" `
  --clean `
  --if-exists `
  --no-owner `
  --no-privileges `
  -f backup_supabase.sql
```

**Formato:** padrão plain (`-Fp` implícito) — **não** `-Fc` / directory.

### 2.2 Matriz de flags solicitadas

| Flag | Usada? | Evidência | Efeito no artefato |
|------|--------|-----------|-------------------|
| `--schema` | **Não** | Ausente no histórico vencedor | Dump **multi-schema** (`auth`, `storage`, `public`, …) — 5.6.7 |
| `--exclude-schema` | **Não** | — | — |
| `--exclude-table` | **Não** | — | — |
| `--exclude-function` | **Não** | — | — |
| `--no-acl` / `--no-privileges` | **Sim** (`--no-privileges`) | Histórico + **0** `REVOKE SELECT` da 015 + quase zero `GRANT`/`OWNER` no SQL (5.6.7) | **Não exporta** ACLs de tabela/RPC; explica **ausência de privilégios** no arquivo |
| `--no-owner` | **Sim** | Histórico + 0× `OWNER TO` no SQL | Owners não restaurados do dump |
| `--clean` / `--if-exists` | **Sim** | Histórico + blocos `DROP` no início do SQL | Restore destrutivo se aplicado às cegas |
| `--data-only` | **Não** | Há `CREATE TABLE` + `COPY` | — |
| `--schema-only` | **Não** | 92× `COPY` | — |
| `--format` | **Não** (plain default) | Cabeçalho plain SQL | — |
| `--verbose` | **Não** no comando pooler | Só em tentativas com host inválido | Sem log verbose arquivado |

### 2.3 O que as flags **não** explicam

| Ausência | Explicável por flags do dump? | Evidência |
|----------|--------------------------------|-----------|
| `user_ai_credentials`, `get_ai_credential_status`, pacote BYOK (030–052) | **Não** | `--exclude-*` não consta; faltam até `CREATE TABLE` / `CREATE FUNCTION` — estado do **banco no instante** do dump (5.6.7), não filtro de `pg_dump` |
| `resolve_coach_context` (054) | **Não** | Função ainda não aplicada no Hosted (5.6.2) — esperado no snapshot pré-054 |
| Policy `student_academy_links_select_own` **presente** no SQL | **Não contradiz** flags | Policies são DDL; exportadas mesmo com `--no-privileges` |

### 2.4 Causas — comprovadas vs não comprovadas

| Afirmação | Status |
|-----------|--------|
| Dump gerado com `pg_dump 18.4`, `--clean --if-exists --no-owner --no-privileges`, conexão **pooler** `aws-1-us-east-2` | **Comprovado** (histórico + cabeçalho) |
| Ausência de ACLs no arquivo por `--no-privileges` | **Comprovado** (flag + conteúdo 5.6.7 + 0× `REVOKE` da 015 no SQL) |
| Ausência de BYOK por exclusão `pg_dump` | **Não comprovado** — incompatible com restante do `public` |
| Ausência de BYOK porque o banco **ainda não tinha** migrations 030+ no instante do dump | **Hipótese forte** (timestamp 13:14 + A6 “backup antes do apply” + deploy BYOK logo após no histórico) — **confirmar com operador / novo dump** |
| Uso do pooler causou perda de objetos | **Não comprovado** — dump completo multi-schema sugere sucesso da conexão |

---

## 3. Cobertura do procedimento anterior

| Dimensão | Incluído no procedimento usado? | Risco |
|----------|-----------------------------------|-------|
| DDL schemas core Supabase + `public` | **Sim** (evidência estrutural) | — |
| Dados (`COPY`) | **Sim** | PII / segredo em arquivo local |
| Funções/RPC existentes no instante | **Sim** (78 em `public`) | BYOK ausente se banco pré-030 |
| Policies RLS (`CREATE POLICY`) | **Sim** | Policy pode existir **sem** grants correspondentes no arquivo |
| Grants / `REVOKE` (ex.: 015) | **Não** (`--no-privileges`) | **Alto** — restaurar pode reabrir `SELECT` via grants padrão |
| Owners | **Não** (`--no-owner`) | Médio em restore fora do Supabase |
| Secrets painel (`AI_CREDENTIALS_ENCRYPTION_KEY`) | **Não** | Esperado |
| Edge Functions | **Não** | Esperado |
| Auth providers / Dashboard config | **Não** | Esperado |
| Manifest (data, flags, hash, versão servidor) | **Não** | Operacional |
| Projeto confirmado | **Sim** (ref no usuário URI) | — |

**Limitação fundamental:** um **`pg_dump` isolado não reproduz um projeto Supabase** (Auth config, Storage policies, Realtime, Edge, secrets, billing do painel, PITR gerenciado).

---

## 4. Divergência RLS — `student_academy_links_select_own` × evidência Hosted 5.6.2

### 4.1 Conceitos (PostgreSQL / PostgREST)

| Mecanismo | O que controla | Consulta típica |
|-----------|----------------|-----------------|
| **Privilégio SQL** (`GRANT` / `REVOKE`) | Se o papel **pode** executar `SELECT` na relação | `information_schema.role_table_grants` (consulta **08** — 5.6.2) |
| **RLS policy** | Quais **linhas** o papel pode ver **se** já tem privilégio | `pg_policies` (consulta **08**) |

A migration **015** revoga `SELECT` em `student_academy_links` para `authenticated` / `anon` / `PUBLIC` — aluno deve usar RPC `get_student_academy_access`. A migration **014** **mantém** a policy `student_academy_links_select_own` como camada legada; com **015** aplicada, o privilégio de tabela some e a policy **não** habilita API REST direta.

### 4.2 Evidência estática comparada

| Fonte | Policy `student_academy_links_select_own` | `REVOKE SELECT` authenticated (015) |
|-------|----------------------------------------|-------------------------------------|
| Repo migrations 014 + 015 | **014:** `CREATE POLICY` | **015:** `REVOKE SELECT` |
| Backup `backup_supabase.sql` | **Presente** (`CREATE POLICY … FOR SELECT TO authenticated`) | **Ausente** no SQL (esperado com `--no-privileges`) |
| Hosted 5.6.2 (consulta 08 grants) | **Não invalidada** pela ausência de SELECT | **Comprovado:** sem `SELECT` para `authenticated`/`anon` em links |

**Conclusão (5.6.8):** a “divergência” reportada em 5.6.7 **não** é necessariamente policy removida no Hosted vs backup; é principalmente **grants (015) aplicados no Hosted** vs **grants não exportados** no backup, enquanto a **policy DDL ainda aparece** no dump. Isso é **coerente** com o modelo de segurança do repo.

### 4.3 Consultas READ-ONLY para validação humana (pós-restore ou pré-apply P7)

Executar no SQL Editor (projeto `dbugchiwqwnrnnnsszel`) — **copiar um bloco por vez**:

```sql
-- V1 — Policies vs privilégios em student_academy_links (metadados)
SELECT 'policies' AS fonte, policyname, cmd, roles::text
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'student_academy_links'
ORDER BY policyname;

SELECT 'grants' AS fonte, grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'student_academy_links'
  AND grantee IN ('anon', 'authenticated', 'PUBLIC', 'service_role', 'postgres')
ORDER BY grantee, privilege_type;

-- V2 — RLS ligado?
SELECT c.relname, c.relrowsecurity AS rls_on, c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'student_academy_links';

-- V3 — Âncora RPC (sem executar com dados sensíveis)
SELECT p.proname, p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'get_student_academy_access';
```

**Interpretação esperada pós-015 no Hosted:** `grants` **sem** `SELECT` para `authenticated`; `policies` pode ainda listar `student_academy_links_select_own`; RPC com `security_definer = true`.

---

## 5. Estratégia recomendada de cobertura

### 5.1 Objetivos de proteção

1. **Ponto no tempo** do Postgres alinhado ao estado real pré-janela (054, rollback, incidente).
2. **Catálogo verificável** offline (BYOK, academia/MT, billing crítico).
3. **ACLs** compatíveis com hardening 015 / RPCs.
4. **Inventário não-SQL** para restauração real em Supabase.

### 5.2 Camadas (complementares)

| Camada | Mecanismo | Cobre |
|--------|-----------|--------|
| **A — Painel** | Backups gerenciados / PITR (plano Supabase) | Recuperação plataforma, janela temporal |
| **B — Dump lógico Postgres** | `pg_dump` ou `supabase db dump` bem parametrizado | DDL + dados + policies; **com ACLs** se possível |
| **C — Manifesto operacional** | JSON/markdown local (sem secrets) | Hash, flags, versões, checklist grep |
| **D — Config fora do banco** | Export documental | Edge Functions list + versão deploy, secrets **nomes apenas**, Auth URLs |

### 5.3 O que incluir no dump lógico (projeto FitCoach)

- Schemas: pelo menos **`public` + `auth`** (autenticação e vínculos); avaliar `storage` se políticas de objeto forem críticas.
- Objetos: tabelas, sequências, índices, constraints, triggers, **funções/RPC**, **RLS policies**, **GRANT/REVOKE** (evitar `--no-privileges` salvo restore planejado com reapply de migrations de hardening).
- Pós-BYOK: incluir check de `user_ai_credentials`, `get_ai_credential_status`, funções proxy/consent (lista R0-B A6).
- Pré/pós-054: `resolve_coach_context` ausente ou presente conforme janela.

### 5.4 O que **não** presume o `pg_dump`

- Secrets Edge, chaves BYOK em Vault/painel.
- Código TypeScript das Edge Functions (fonte: repo + deploy).
- Configuração Auth (providers, redirect URLs).
- Buckets Storage e arquivos de usuário.

---

## 6. Procedimento documentado — **novo backup** (não executar nesta fase)

### 6.1 Pré-condições

- [ ] Janela acordada; **P7** / apply 054 não misturados sem runbook.
- [ ] Senha de banco **não** digitada em histórico interativo — usar `PGPASSWORD` efêmero ou `%APPDATA%\postgresql\pgpass.conf` com permissões restritas.
- [ ] **Rotacionar** senha do banco se já apareceu em histórico de shell (fato 5.6.8 — **sem** republicar segredo).
- [ ] Confirmar projeto: `dbugchiwqwnrnnnsszel` (Dashboard URL + `supabase projects list`).

### 6.2 Coleta de metadados (antes do dump)

```powershell
$tsUtc = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
pg_dump --version | Tee-Object -FilePath "D:\Backup banco de dados do fitcoach\manifest_$tsUtc.txt"
# Registrar server_version via consulta READ-ONLY no Editor (operador):
#   SELECT version(), current_setting('server_version_num');
```

### 6.3 Dump recomendado (template — substituir host e credencial)

**Preferência Supabase:** host direto `db.dbugchiwqwnrnnnsszel.supabase.co` (porta **5432**, `sslmode=require`), usuário `postgres` — **evitar pooler transaction mode** para dumps longos quando possível. URI pooler só se direto indisponível; registrar qual foi usado.

```powershell
$OutDir  = "D:\Backup banco de dados do fitcoach"
$ts      = Get-Date -Format "yyyyMMdd-HHmmss"
$OutFile = Join-Path $OutDir "backup_supabase_$ts.sql"

# Conexão: variável de ambiente — NÃO colar senha no comando echo/histórico.
# $env:PGPASSWORD = '...'   # somente na sessão atual; Clear-History após se necessário.

pg_dump `
  -h db.dbugchiwqwnrnnnsszel.supabase.co `
  -p 5432 `
  -U postgres `
  -d postgres `
  --format=plain `
  --verbose `
  --clean --if-exists `
  --no-owner `
  -f $OutFile

# REMOVIDO em relação ao backup antigo: --no-privileges
# Motivo: preservar GRANT/REVOKE (migration 015 e RPCs).
```

**Alternativa CLI** (com projeto linkado localmente):

```powershell
supabase db dump --linked -f $OutFile
```

Registrar no manifest se o CLI propagou `--no-privileges` (ver saída / documentação da versão CLI usada).

### 6.4 Pós-dump (mesma pasta, sem commit)

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath $OutFile | Format-List
Get-Item -LiteralPath $OutFile | Select-Object Length, CreationTime, LastWriteTime
Select-String -LiteralPath $OutFile -Pattern "PostgreSQL database dump complete","Dumped from database version" 
```

### 6.5 Checklist grep offline (BYOK + 054)

```powershell
$patterns = @(
  'get_ai_credential_status',
  'user_ai_credentials',
  'ai_proxy_rate_buckets',
  'student_ai_individual_consent',
  'get_user_company_links',
  'get_student_academy_access',
  'resolve_coach_context',
  'REVOKE SELECT ON TABLE public.student_academy_links'
)
foreach ($p in $patterns) {
  $c = (Select-String -LiteralPath $OutFile -Pattern $p -SimpleMatch).Count
  Write-Output "$p : $c"
}
```

**Expectativa pós-BYOK, pré-054:** primeiros quatro **≥ 1**; `resolve_coach_context` **0**; `REVOKE SELECT … student_academy_links` **≥ 1** se ACLs exportadas.

### 6.6 Limitações de restauração (documentar no manifest)

- Restore full em projeto Supabase novo exige runbook DBA + Auth + Storage + realinhamento de keys.
- `--clean` apaga objetos existentes — **perigoso** em produção.
- Sem camada A (PITR), rollback só de RPC única pode ser feito por migration inversa, não por restore parcial trivial.
- Arquivo contém **PII** — criptografar disco / não sincronizar com Git.

---

## 7. Critérios para validar o **novo** backup

| ID | Critério | Pass? |
|----|----------|-------|
| C1 | Arquivo termina com `PostgreSQL database dump complete` | |
| C2 | SHA-256 e bytes registrados no manifest | |
| C3 | `Dumped from database version` = **17.12** (ou versão atual documentada do Hosted) | |
| C4 | Lista R0-B BYOK: **14/14** padrões com contagem > 0 | |
| C5 | `get_user_company_links` + `get_student_academy_access` presentes | |
| C6 | `REVOKE SELECT` em `student_academy_links` **presente** **ou** manifest explica reapply planejado da **015** | |
| C7 | Manifest registra **flags exatas** (especialmente ausência de `--no-privileges`) | |
| C8 | Operador confirmou instante **após** BYOK se BYOK já está em produção | |
| C9 | Reexecução consultas **02 + 08 + 09-E** (`FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`) no Hosted e comparação nominal com grep C4–C6 | |

Falha em **C4** com Hosted pós-A6 = dump **desatualizado** ou projeto errado — **bloquear** uso como linha de base para P7.

---

## 8. Segurança operacional identificada

- Senha de banco e URI **apareceram em texto claro** no histórico PowerShell local (linha correlata ao `pg_dump` do projeto). **Recomendação:** rotacionar senha no painel Supabase, invalidar senhas antigas em histórico compartilhado, adotar `pgpass` ou prompt seguro.
- **Não** commitar `backup_supabase.sql` (já orientado no commit `71281b4`).
- Pooler na URI: registrar no manifest; preferir host **direto** para dumps.

---

## 9. Veredito

### **PROCEDIMENTO NECESSITA CORREÇÃO**

**Motivos (evidenciados):**

1. Procedimento **não versionado** (somente interativo); tentativas inválidas no histórico.
2. Uso de **`--no-privileges`** — omissão comprovada de ACLs; explica lacuna vs Hosted 5.6.2 em **grants**, não em policies.
3. **Sem manifest** (hash/flags/versão já existiam só na auditoria 5.6.6 posterior).
4. Snapshot **incompatível** com estado pós-BYOK esperado em 5.6.2 (ausência de catálogo BYOK — 5.6.7), com forte indício temporal de backup **antes** do apply A6.
5. Credencial exposta em histórico de shell.

**Não aplicável:** **PROCEDIMENTO VALIDADO** (itens acima); **PROCEDIMENTO NÃO IDENTIFICADO** (comando principal **identificado** no histórico PSReadLine + correlação com cabeçalho `pg_dump 18.4`).

---

## 10. Referências

- `docs/audits/FASE_IA_A5_6_6_VALIDACAO_BACKUP_LOCAL.md`
- `docs/audits/FASE_IA_A5_6_7_DIVERGENCIA_BACKUP_SCHEMA.md`
- `docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md` (§4, consulta 08)
- `docs/audits/FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`
- `docs/audits/FASE_IA_A6_RUNBOOK_APPLY_BYOK_HOSTED.md` / `FASE_IA_A6_EVIDENCIA_APPLY.md`
- `supabase/migrations/014_academy_activation_code_protection.sql`, `015_academy_links_select_privilege_hardening.sql`

---

**P7:** permanece **PENDENTE**. **Aguardando revisão humana.**