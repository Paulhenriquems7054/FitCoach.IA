# IA-A.5.6.9 — Saneamento de credencial exposta no PowerShell

**Data:** 2026-12-15  
**Projeto:** FitCoach.IA — Supabase `dbugchiwqwnrnnnsszel`  
**Contexto:** exposição documentada em `FASE_IA_A5_6_8_AUDITORIA_PROCEDIMENTO_BACKUP.md` (comando `pg_dump` / `supabase db dump` com URI completa no histórico).  
**Premissa (operador):** senha do banco **já rotacionada** no painel Supabase — esta fase **não** acessa o Hosted para validar a rotação.

**Confirmação de restrições:** sem Hosted, SQL remoto, backup, restore, migrations, deploy, commit ou push. **Nenhuma senha, URI com credencial ou segredo aparece neste relatório.**

---

## 1. Locais investigados

| Área | Caminho / escopo | Resultado |
|------|------------------|-----------|
| Histórico PowerShell (PSReadLine) | `%APPDATA%\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt` | **Entradas comprometidas encontradas** (ver §2) |
| Repositório `FitCoach.IA-main` | `*.ps1`, `*.bat`, `*.md`, `env*`, `supabase/.temp/` | **Sem** senha de Postgres do projeto em scripts versionados |
| Dump local | `D:\Backup banco de dados do fitcoach\backup_supabase.sql`, `backup_supabase.sql` (raiz) | Conexão **não** embutida no SQL (apenas dados/DDL) |
| `.env.local` | Raiz do repo | Chaves: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, `VITE_GEMINI_API_KEY` — **sem** `DATABASE_URL` / senha de `postgres` |
| Pooler CLI | `supabase/.temp/pooler-url` | URI **sem** senha (`postgres.<ref>@…pooler…`) |
| Auditoria 5.6.8 | `docs/audits/FASE_IA_A5_6_8_AUDITORIA_PROCEDIMENTO_BACKUP.md` | Comando **redigido** (`***` / placeholders) |
| Transcrições Cursor (fora do repo) | `agent-transcripts\` (múltiplos `.jsonl` / compaction) | **Possível cópia** de trechos de histórico/tool — ver §5 |
| Git | `git` indisponível no PATH nesta sessão | **Não verificado** via CLI; busca em repo não listou URI com credencial em arquivos rastreados além de docs redigidos |

---

## 2. Entrada comprometida localizada

**Arquivo:** `ConsoleHost_history.txt`  
**Padrão (descritivo, sem segredo):**

- URIs `postgresql://postgres.<project-ref>:<senha>@aws-1-us-east-2.pooler.supabase.com:5432/postgres`
- `pg_dump "<URI acima>"` com flags `--clean --if-exists --no-owner --no-privileges`
- `npx supabase db dump --db-url "<URI acima>"`
- Tentativas `pg_dump -h https://supabase.com … -U postgres.<project-ref>` (host inválido; mesma sessão de backup)
- Variante com `-h $host_db` e usuário `postgres.<project-ref>`

**Contagem:** **12 linhas** (numeradas **62352, 62355–62357, 62359, 62361, 62363, 62365, 62367, 62369, 62371, 62375** na versão pré-saneamento; total **62418** linhas).

**Correlação temporal:** alinhada ao dump `backup_supabase.sql` (2026-12-14 ~13:13) e à fase 5.6.8.

---

## 3. Arquivos saneados

| Artefato | Ação | Detalhe |
|----------|------|---------|
| `ConsoleHost_history.txt` | **12 linhas removidas** | Demais **62406** linhas preservadas (62418 − 12) |
| Verificação pós-saneamento | `postgresql://postgres.<ref>:` no histórico | **0** ocorrências |
| Backup temporário `.bak-ia-a5-6-9-*` | **Excluído** após saneamento | Continha cópia **integral** do histórico pré-tratamento (incluía segredos); removido para não criar segunda superfície de exposição |

**Não alterados (sem relação direta ou aguardando revisão humana):**

- Código-fonte, migrations, `.env.local`, `pooler-url`
- Transcrições Cursor (§5)

---

## 4. Configurações que precisam de atualização manual

Após rotação no painel Supabase, o operador deve confirmar/atualizar **manualmente** (esta fase **não** editou):

| Local | Motivo |
|-------|--------|
| **Painel Supabase → Database → password** | Fonte de verdade pós-rotação (já feito pelo operador, conforme escopo da fase) |
| **`%APPDATA%\postgresql\pgpass.conf`** (se existir) | Entrada para `db.<ref>.supabase.co` ou pooler |
| **Variáveis de sessão** (`PGPASSWORD`, `SUPABASE_DB_URL`, `DATABASE_URL`) em scripts pessoais | Podem ainda apontar para senha antiga |
| **Gerenciador de senhas / notas** | Se a senha foi colada durante o backup |
| **CI/CD / Railway / Vercel / outros hosts** | Somente se `postgres` direto ou URL com senha foi configurado (`.env.local` do app **não** usa senha DB) |
| **Outros históricos** (PowerShell ISE, bash, prompt CMD) | **Não** inspecionados nesta fase |

**`.env.local` (FitCoach):** não contém senha de banco; **não** exige troca por esta exposição específica (anon key ≠ senha `postgres`).

---

## 5. Riscos residuais

| Risco | Severidade | Mitigação sugerida |
|-------|------------|---------------------|
| Transcrições Cursor com grep do histórico (ex.: sessão 974993eb…, compaction `segment_000.md`) | **Média** | Revisão humana; redigir ou excluir trechos com URI/senha; não commitar transcrições |
| Backup de histórico em ferramentas de backup de disco / OneDrive | **Baixa–média** | Busca offline por nome `ConsoleHost_history` em backups |
| Senha antiga ainda em clipboard / notificação | **Baixa** | Descartar clipboard; não reutilizar |
| Validação “senha antiga inválida” | **Operacional** | Confirmar no painel ou `psql` com senha antiga (falha esperada) — **fora do escopo do agente** (sem Hosted) |
| `backup_supabase.sql` / cópia no repo | **Dados**, não senha DB | Manter fora do Git; não é vetor da senha rotacionada, mas contém PII |
| Git: `backup_supabase.sql` não listado em `.gitignore` | **Média** (acidental commit) | Adicionar à `.gitignore` em fase futura se desejado |

**Cópias pendentes de decisão humana (não modificadas pelo agente):**

1. `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\974993eb-ec6f-48ec-8ed1-a4255a21a9a7\974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl`
2. `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\86c3dc29-33be-4bd2-9196-2d0666ee733d\86c3dc29-33be-4bd2-9196-2d0666ee733d.jsonl`
3. `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\f5c4cd14-cd09-4ba1-84d3-6bf61574173c\compaction\segment_000.md`

---

## 6. Confirmações de segurança (checklist)

| Item | Estado |
|------|--------|
| Senha antiga invalidada no Supabase | **Assumido conforme operador** (rotação declarada na abertura da fase) — **não testado** pelo agente |
| Histórico PSReadLine tratado (entradas `pg_dump`/URI com credencial do ref) | **Sim** — 12 linhas removidas |
| Segredo exibido neste relatório | **Não** |
| Nova credencial solicitada ou armazenada pelo agente | **Não** |
| Segredo registrado em Git pelo agente nesta fase | **Não** |
| Repositório alterado (código/migrations) | **Não** — apenas este documento de auditoria |

---

## 7. Veredito

### **HISTÓRICO SANEADO — RESSALVAS RESIDUAIS**

- **Concluído:** remoção seletiva no `ConsoleHost_history.txt` e eliminação do arquivo `.bak` temporário que continha o histórico pré-saneamento.
- **Pendente (humano):** limpeza/redação das **transcrições Cursor** listadas em §5; confirmação explícita de que a **senha antiga falha** ao conectar; atualização de **pgpass** / scripts pessoais se aplicável.

**Próxima operação sensível (ex.: backup 5.6.8 §6):** aguardar **revisão humana** e usar `PGPASSWORD` efêmero ou `pgpass` — **nunca** URI com senha na linha de comando.

---

**P7:** sem alteração. **Aguardando revisão humana** antes de nova operação.