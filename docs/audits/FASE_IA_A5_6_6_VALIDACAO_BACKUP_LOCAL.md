# IA-A.5.6.6 — Validação do backup local FitCoach.IA (P2 runbook)

**Data auditoria:** 2026-12-15  
**Pasta:** `D:\Backup banco de dados do fitcoach`  
**Projeto Supabase (ref.):** `dbugchiwqwnrnnnsszel`  
**Uso:** suporte à avaliação do requisito **P2** (runbook IA-A.5.6.3) — **não** substitui decisão humana nem autorização **P7**.

---

## 1. Arquivos encontrados

| Nome | Caminho | Bytes | Criado | Modificado | Extensão |
|------|---------|------:|--------|------------|----------|
| `backup_supabase.sql` | `D:\Backup banco de dados do fitcoach\backup_supabase.sql` | **972 048** | 2026-12-14 13:15:52 | 2026-12-14 13:14:29 | `.sql` |

**Inventário:** um único arquivo na pasta (sem subpastas, sem `.dump` / `.tar` / directory format).

**Observação:** existe cópia de **mesmo tamanho** (972 048 bytes) em `d:\FitCoach.IA-main\backup_supabase.sql` no repositório — **não** comparado hash-to-hash nesta fase; tratar como possível duplicata local.

**SHA-256:**

`E2254C6C0599D1060314D380B8C9DCDF7B715117697F8694C5058860588F0FC8`

---

## 2. Formato identificado

| Atributo | Valor |
|----------|--------|
| Tipo | **PostgreSQL plain SQL** (`pg_dump` modo texto / **`-Fp`**) |
| Não é | Custom (`-Fc`), directory, tar |
| Cabeçalho | `-- PostgreSQL database dump` |
| Rodapé | `-- PostgreSQL database dump complete` + `Completed on 2026-12-14 13:14:29` |
| Proteção PG 17+ | Diretivas `\restrict` / `\unrestrict` presentes (conteúdo **omitido** neste relatório) |

**Leitura:** arquivo aberto e analisado com PowerShell/`Select-String`/`Get-Content` — **sem** `psql`, **sem** restauração.

`pg_restore --list` **não aplicável** (não é formato custom).

---

## 3. Tamanho, estrutura e integridade

| Verificação | Resultado |
|-------------|-----------|
| Arquivo vazio | **Não** (972 048 bytes) |
| Formato reconhecido | **Sim** (dump pg_dump padrão) |
| Erros de leitura | **Nenhum** na inspeção |
| Conclusão do dump | **Evidência positiva:** início `Started on 2026-12-14 13:13:16` (cabeçalho) e fim `Completed on 2026-12-14 13:14:29` + marcador `dump complete` |
| Linhas (aprox.) | ~15 998 |
| Blocos `COPY` | **92** (vários schemas, incl. `auth`, `public`, etc.) |

**Schema e dados:** inclui DDL (`CREATE SCHEMA`, `CREATE FUNCTION`, `CREATE TABLE`, …) e carga via `COPY` (ex.: `COPY public.company_licenses`, `COPY public.academy_subscriptions`, `COPY public.users`). **Não** foram listados nem reproduzidos conteúdos de linhas de dados (PII).

**Objetos relevantes à RPC 054 (amostra estática):**

| Objeto | No backup? |
|--------|------------|
| `public.company_licenses` (COPY + schema) | **Sim** |
| `public.academy_subscriptions` | **Sim** |
| `public.get_user_company_links` | **Sim** (CREATE FUNCTION) |
| `public.resolve_coach_context` | **Não** (0 ocorrências — consistente com pré-054) |
| `public.get_ai_credential_status` | **Não** (0 ocorrências) |

**Nota temporal:** `FASE_IA_A6_EVIDENCIA_APPLY.md` registra apply BYOK no **mesmo dia** 2026-12-14. Este dump **não** contém `get_ai_credential_status`; pode ser snapshot **anterior** ao apply BYOK ou escopo/export incompleto para objetos BYOK. **Não** inferir ordem exata sem confirmação do operador.

---

## 4. Compatibilidade

| Item | Valor |
|------|--------|
| Versão do banco (dump) | **17.12** (`-- Dumped from database version 17.12`) |
| Hosted (evidência 5.6.2) | **17.12** (`server_version_num` 170012) |
| Ferramenta | **pg_dump 18.4** |
| Compatibilidade alvo | Dump de PG **17** em geral restaurável em PG **17**; `pg_dump` 18 → servidor 17 é combinação **usualmente suportada** para plain SQL — **não testada** aqui |

**Escopo do dump:** inclui schemas Supabase (`auth`, `storage`, `realtime`, `public`, …) — restauração **completa** em projeto Supabase Hosted **não** é operação trivial e **não** foi validada; rollback de **apenas** `public.resolve_coach_context` via PITR/partial é o cenário runbook mais plausível.

---

## 5. Limitações

1. **Restaurabilidade não comprovada** — nenhum `pg_restore`/`psql` de teste em banco isolado.
2. **Tamanho (~950 KB)** — pode refletir base com poucos dados ou tabelas vazias em muitos `COPY`; **não** prova backup “completo” de todos os volumes de produção.
3. **Idade** — 2026-12-14; para apply 054 em 2026-12-15 o responsável deve decidir se exige **novo** backup imediato antes do paste.
4. **Divergência BYOK** — ausência de `get_ai_credential_status` no arquivo vs. evidência de apply A6 no mesmo dia.
5. **PII** — o arquivo contém `COPY auth.users` e `COPY public.users`; armazenamento e restauração exigem política de segurança; este relatório **não** expõe dados.
6. **P2 runbook** — evidência **documental parcial**; não equivale a “backup recuperável testado”.

---

## 6. Veredito do backup

**Classificação:** **LEGÍVEL, MAS RESTAURABILIDADE NÃO COMPROVADA**

| Critério | Avaliação |
|----------|-----------|
| Arquivo legível e formato válido | **Sim** |
| Marcadores de início/fim de dump | **Sim** |
| SHA-256 registrado | **Sim** |
| Restore testado | **Não** |
| Adequação isolada para fechar **P2** sem ressalvas | **Não** — recomenda-se confirmação humana: backup aceito para janela 054 **ou** novo snapshot/PITR imediatamente antes do apply |

**Impacto em IA-A.5.6.5:** requisito **P2** pode passar de **PENDENTE** para **PARCIALMENTE ATENDIDO (evidência local 2026-12-14)** somente após aceite explícito do responsável no §11 do runbook — **fora do escopo** desta auditoria automática.

---

## 7. Recomendações para o responsável (sem executar aqui)

1. Registrar no runbook §11: caminho, SHA-256, data/hora do backup aceito para a janela 054.
2. Se apply 054 ocorrer após mudanças post-2026-12-14 13:14, gerar **novo** backup/PITR.
3. Não commitar `backup_supabase.sql` no Git (contém dados sensíveis).
4. Para validação forte de P2: restauração de prova em instância **descartável** (fase futura, fora deste escopo).

---

## Confirmações finais

- [x] **Nenhum arquivo** da pasta de backup foi modificado ou excluído  
- [x] **Nenhuma restauração** executada  
- [x] **Nenhum SQL remoto** / nenhuma operação Hosted  
- [x] Migration **054 não aplicada**  
- [x] **P7 pendente**  
- [x] **IA-A.5.7 não iniciada**  

Aguardar revisão humana antes de qualquer apply ou restauração.