# IA-A.5.6.10 — Auditoria e saneamento de transcrições com credencial antiga

**Data:** 2026-12-15  
**Projeto:** FitCoach.IA — Supabase `dbugchiwqwnrnnnsszel`  
**Derivado de:** `FASE_IA_A5_6_9_SANEAMENTO_CREDENCIAL.md`  
**Modo:** auditoria local; **execução de saneamento não realizada** nesta entrega (aguardando revisão humana conforme ETAPA 2).

**Garantia:** este relatório **não** reproduz senhas, tokens nem URIs completas com credencial.

---

## 1. Arquivos examinados

| # | Caminho completo | Linhas | Papel |
|---|------------------|-------:|-------|
| A | `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\974993eb-ec6f-48ec-8ed1-a4255a21a9a7\974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl` | **2740** | Sessão principal (IA-A.5.6.x / backup) |
| B | `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\86c3dc29-33be-4bd2-9196-2d0666ee733d\86c3dc29-33be-4bd2-9196-2d0666ee733d.jsonl` | **126** | Sessão relacionada ao projeto |
| C | `C:\Users\Paulo Henrique\.cursor\projects\d-FitCoach-IA-main\agent-transcripts\f5c4cd14-cd09-4ba1-84d3-6bf61574173c\compaction\segment_000.md` | **19 191** | Compaction markdown (histórico resumido) |

**Observação:** existe também `f5c4cd14-…/f5c4cd14-….jsonl` na mesma pasta — **fora** do escopo nominal desta fase; varredura rápida **não** encontrou padrão de URI com credencial do ref FitCoach (0 ocorrências dos padrões críticos).

**Cópias / sync:** não foram encontrados `.bak`, duplicatas ou mirrors adicionais desses três caminhos além do diretório `agent-transcripts` do projeto Cursor.

---

## 2. Ocorrências encontradas (sem segredos)

### 2.1 Classificação de padrões

| Padrão | Credencial efetiva? | Ação recomendada |
|--------|---------------------|------------------|
| `postgresql://postgres.<ref>:<segredo>@…pooler…` | **Sim** | Redigir `<segredo>` → `***` |
| `pg_dump "postgresql://…"` / `supabase db dump --db-url "…"` com segmento user:senha | **Sim** | Mesma redação na substring |
| `dbugchiwqwnrnnnsszel` (URL pública, project-ref, runbooks) | **Não** | Manter |
| `aws-1-us-east-2.pooler.supabase.com` sem user:senha na mesma string | **Não** | Manter |
| Texto já redigido (`***`, `REDACTED`, `omitidas`) | **Não** | Manter |

### 2.2 Por arquivo

#### A — `974993eb-….jsonl`

| Linha | Tipo | Credencial exposta? | Detalhe (sem conteúdo) |
|------:|------|---------------------|-------------------------|
| **2727** | Registro JSONL `role=assistant` (mensagem longa, ~19 k caracteres) | **Sim** — **1** substring URI `postgresql://postgres.<ref>:<senha>@…pooler…` embutida; menção a `pg_dump` com o mesmo ref | Origem provável: eco de saída de ferramenta grep do histórico PowerShell (fase 5.6.8) |
| **2736** | Registro `assistant` (~8 k caracteres) | **Não** | Referência ao pooler / procedimento **sem** URI com senha |
| Demais **143** linhas com project-ref | Metadado público | **Não** | — |

**Validação JSONL (pré-edição):** **2740/2740** linhas parseiam como JSON válido (`ConvertFrom-Json` linha a linha).

#### B — `86c3dc29-….jsonl`

| Padrão URI com senha / codificação associada ao ref | **0** linhas |
| Linhas com project-ref apenas | **31** (não sensíveis) |

**Validação JSONL:** **126/126** linhas JSON válidas.

#### C — `segment_000.md`

| Linha | Credencial exposta? | Detalhe |
|------:|---------------------|---------|
| **8969** | **Não** | Linha curta (~92 caracteres) com host pooler; **0** URIs com segmento senha; **0** padrões codificados associados ao incidente 5.6.9 |
| Outras 26 linhas com ref | **Não** | Contexto documental |

---

## 3. Plano de saneamento (pré-aprovacao)

### 3.1 Decisão por arquivo

| Arquivo | Alterar? | Motivo |
|---------|----------|--------|
| **A** (`974…jsonl`) | **Sim** — **1 linha** | Única exposição efetiva (L2727) |
| **B** (`86…jsonl`) | **Não** | Sem credencial |
| **C** (`segment_000.md`) | **Não** | Sem credencial no conteúdo auditado |

### 3.2 Procedimento técnico proposto (arquivo A)

1. **Não** criar backup em claro (evitar nova cópia da senha). Opcional: copiar arquivo para local offline criptografado **após** redação, se política do operador exigir arquivo antes/depois.
2. Carregar **somente** a linha **2727** (e revalidar que o índice não deslocou).
3. Aplicar redação **in-place** na string JSON (preservar uma linha = um JSON):
   - Substituir, em todas as substrings afetadas:  
     `postgresql://postgres.dbugchiwqwnrnnnsszel:<QUALQUER_TEXTO_ATE_@>@`  
     por  
     `postgresql://postgres.dbugchiwqwnrnnnsszel:***@`
   - Não alterar project-ref, host pooler nem flags `pg_dump` fora do segmento de senha.
4. Reescrever o arquivo com as **2739** linhas intactas + linha 2727 redigida.
5. **Validação pós-edição:**
   - `2740/2740` linhas: `ConvertFrom-Json` sem erro.
   - Varredura: **0** ocorrências do regex URI com segmento senha (`postgresql://postgres.<ref>:…@`).
6. **Não** remover o registro 2727 inteiro (preserva continuidade da sessão).

### 3.3 Riscos do plano

| Risco | Mitigação |
|-------|-----------|
| Quebra de escape Unicode no JSON | Validar parse JSON após cada tentativa; desfazer se `ConvertFrom-Json` falhar |
| Senha em forma não prevista (outro encoding) | Re-scan com padrões da 5.6.9; se restar hit, abortar e escalar |
| Compaction desatualizada vs jsonl | `segment_000` já sem credencial; se recompactar, reauditar |

### 3.4 Status de aprovação

| Item | Estado |
|------|--------|
| Plano apresentado | **Sim** (esta seção) |
| Autorização explícita do responsável para ETAPA 3 | **Sim** (`autorizado IA-A.5.6.10 ETAPA 3`) |
| Saneamento executado | **Não** — **interrompido** na pré-condição §3.2 item 4 (ver §4) |

---

## 4. Arquivos saneados

### Tentativa ETAPA 3 — **2026-12-15** (horário local da execução do agente)

| Campo | Valor |
|-------|--------|
| Autorização | `autorizado IA-A.5.6.10 ETAPA 3` |
| Arquivo alvo | `974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl` |
| Alteração no disco | **Nenhuma** (pré-condição falhou antes da redação) |
| Motivo da interrupção | Contagem de linhas e de URIs com credencial **divergiram** da auditoria original |

**Pré-checagens no momento da execução:**

| Verificação | Esperado (autorização) | Observado | Resultado |
|-------------|------------------------|-----------|-----------|
| Linhas no arquivo | **2740** | **2749** | **Falha** (+9 registros desde a auditoria READ-ONLY) |
| Ocorrências URI `postgresql://postgres.<ref>:<senha>@` no arquivo | **exatamente 1** | **3** (linha **2727**: 1; linha **2746**: 2) | **Falha** |
| Parse JSONL | — | **2749/2749** válidas (estado atual, sem edição) | Informativo |

**Registro 2727:** continua com **1** exposição efetiva (não redigida).  
**Registro 2746:** **novo** desde a auditoria inicial — **2** exposições no mesmo JSONL (provável eco de ferramenta de busca na mesma sessão).  
**Ocorrências redigidas:** **0**.  
**Varredura pós-saneamento:** não aplicável (arquivo inalterado).  
**Integridade registros não alterados:** não aplicável (sem edição).

**Próxima ação recomendada (humano):** emitir autorização **ampliada** explicitando redação na(s) linha(s) **2727** e **2746** (ou varredura “todas as URIs com senha no arquivo”) e aceitar contagem **2749** linhas; então reexecutar ETAPA 3 com validação pós-edição **2749/2749**.

---

## 5. Validação de integridade

| Verificação | Momento | Resultado |
|-------------|---------|-----------|
| JSONL A — linhas válidas | Pré-edição | **2740/2740** OK |
| JSONL B — linhas válidas | Pré-edição | **126/126** OK |
| URI com senha — arquivo A | Pré-edição | **1** linha (2727) |
| URI com senha — B, C | Pré-edição | **0** |
| Pós-redação | ETAPA 3 tentada | **Não executada** (interrupção pré-edição) |
| Estado atual arquivo A | Pós-tentativa | **2749** linhas; **3** URIs com credencial (L2727, L2746); JSON **2749/2749** OK |

---

## 6. Riscos residuais

| Risco | Notas |
|-------|--------|
| Outras sessões em `agent-transcripts/` não listadas | Busca spot em `f5c4cd14-….jsonl` negativa; varredura completa do diretório pode ser feita em fase futura |
| Cloud/sync Cursor | Transcrições podem existir em infraestrutura Cursor — **fora** do controle local; rotação de senha já mitiga |
| `ConsoleHost_history` | Tratado em 5.6.9 |
| Reintrodução via grep de histórico | Proibir grep de `ConsoleHost_history` sem redação em ferramentas |

---

## 7. Veredito

### **SANEAMENTO NÃO CONCLUÍDO — PRÉ-CONDIÇÃO BLOQUEADA**

- **Credencial antiga ainda presente:** **sim** — **3** substrings em **2** registros (**2727**, **2746**) do jsonl `974993eb-…`.
- **ETAPA 3:** autorização recebida, mas procedimento **§3 item 4** impôs **parada sem alterar o arquivo** (≠1 ocorrência no arquivo; ≠2740 linhas).
- **Demais arquivos alvo (86…, segment_000):** sem mudança; permanecem limpos para os padrões do incidente.
- **Próximo passo:** revisão humana + autorização ampliada (ver §4); **não** iniciar backup (5.6.8 §6) até saneamento concluído com validação **N/N** JSONL.

---

**Restrições cumpridas:** sem Hosted, SQL, backup em claro, senha nova, commit/push/deploy; **apenas** `FASE_IA_A5_6_10_TRANSCRICOES_CREDENCIAL.md` atualizado documentalmente; jsonl **inalterado**.

**Aguardando revisão humana.**

---

## 8. IA-A.5.6.10-R2 — Auditoria ampliada (READ-ONLY)

**Data/hora:** 2026-12-15 (execução do agente, horário local).  
**Modo:** somente leitura — **nenhuma** redação nesta subfase.  
**Arquivo único:** `974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl`.

### 8.1 Checagens obrigatórias

| # | Verificação | Resultado |
|---|-------------|-----------|
| 1 | Arquivo existe | **Sim** |
| 2 | Contagem de registros | **2756** (não 2749 do relatório anterior) |
| 3 | JSONL linha a linha | **2756/2756** válidas |
| 4 | As **3** URIs do relatório anterior ainda presentes? | **Parcial** — L**2727** (1) e L**2746** (2) **sim**; total URI com senha agora **4** (+1 em L**2750**) |
| 5 | Ocorrência nova vs relatório §4 | **Sim** — registro **2750** (`assistant`, 1 URI com senha); registros **2749–2756** acrescentados após a tentativa ETAPA 3 |
| 6 | Fragmentos sensíveis fora do regex URI | **3** linhas adicionais (**2733**, **2742**, **2744**) com padrões de eco grep (codificação URL / colchetes) — **sem** URI completa no mesmo registro |

### 8.2 Inventário de exposição (sem segredos)

**URI Postgres pooler do ref FitCoach (`postgresql://postgres.<ref>:<senha>@…`):**

| Registro | Qtde URI c/ senha | `role` | Credencial antiga? | Notas |
|---------:|------------------:|--------|-------------------|--------|
| **2727** | **1** | assistant | **Sim** | Já conhecido (5.6.8 grep histórico) |
| **2746** | **2** | assistant | **Sim** | Já conhecido (tentativa ETAPA 3) |
| **2750** | **1** | assistant | **Sim** | **Novo** — sessão R2 / auditoria |
| **Total** | **4** | | | **≠ 3** — bloqueia a frase de autorização “3 ocorrências / 2749 registros” |

**Fragmentos associados ao incidente (eco de ferramenta — não são URI completas):**

| Registro | Padrões detectados | `role` | Ação proposta (pendente decisão humana) |
|---------:|-------------------|--------|----------------------------------------|
| **2733** | fragmento codificado URL | assistant | Redigir substring sensível → `***` **somente** se autorização cobrir “fragmentos grep” |
| **2742** | codificado + colchetes | assistant | Idem |
| **2744** | codificado + colchetes | assistant | Idem |

### 8.3 Plano de execução (ETAPA 2 R2) — **não executado**

**Interrupção regulatória:** a contagem **4** URI ≠ **3** previstas no texto-modelo de autorização §5 do R2. **Não** reutilizar a frase com “3 ocorrências” nem “2749 registros”.

#### Plano A — somente URIs (escopo mínimo alinhado ao objetivo “URI com credencial”)

| Registro | Qtde | Tipo | Credencial antiga | Ação proposta |
|---------:|-----:|------|-------------------|---------------|
| 2727 | 1 | URI pooler `postgres.<ref>` | Sim | Substituir segmento senha por `***` (global no registro) |
| 2746 | 2 | URI pooler | Sim | Idem (2 substituições) |
| 2750 | 1 | URI pooler | Sim | Idem |
| **Soma** | **4** | | | **4** redações pontuais; **2752** registros inalterados |

**Validação pós-execução (Plano A):** **2756/2756** JSON; **4** redações; **0** URI `postgres.<ref>:<senha>@`; hashes dos **2752** demais registros idênticos ao pré-edit em memória.

**Frase de autorização sugerida (humano):**

`AUTORIZADO IA-A.5.6.10 ETAPA 3 — AMPLIAR PARA TODAS AS 4 OCORRÊNCIAS URI NO ARQUIVO 974993eb, PRESERVANDO OS 2756 REGISTROS.`

#### Plano B — URIs + fragmentos grep (escopo estendido)

Inclui Plano A **mais** redação controlada nos registros **2733**, **2742**, **2744** (substituir apenas substrings classificadas como sensíveis, validar JSON após cada registro).

**Frase de autorização sugerida (humano):**

`AUTORIZADO IA-A.5.6.10 ETAPA 3 — PLANO B URI E FRAGMENTOS GREP, ARQUIVO 974993eb, 2756 REGISTROS.`

### 8.4 ETAPA 3 R2 — status

| Item | Estado |
|------|--------|
| Auditoria READ-ONLY | **Concluída** (§8.1–8.2) |
| Plano apresentado | **Sim** (§8.3 — Planos A e B) |
| Redação executada | **Não** — aguardando frase de autorização **atualizada** (≠ 3 ocorrências) |
| Arquivo jsonl alterado | **Não** |

### 8.5 Riscos residuais (R2)

| Risco | Nota |
|-------|------|
| Crescimento contínuo da sessão | Novos registros (**2751–2756**) podem reintroduzir eco de ferramentas — reauditar imediatamente antes de editar |
| Linha **2755** | JSON válido; `role` vazio; tratar como registro legítimo na contagem |
| Fragmentos sem URI | Permanecem expostos se só Plano A for autorizado |
| Frase de autorização desatualizada | Usar **4** URIs e **2756** linhas ou Plano B explícito |

---

## 9. Veredito atualizado (pós-R2 READ-ONLY)

### **SANEAMENTO NÃO CONCLUÍDO — AGUARDAR AUTORIZAÇÃO AMPLIADA (4 URI / 2756 REGISTROS)**

- **Execução:** nenhuma redação nesta entrega R2.  
- **Próximo passo:** humano emite frase §8.3 (Plano A ou B) → então executar §6–7 do prompt R2 com revalidação imediata pré-edição.

**Sem operações Hosted.**

---

## 10. IA-A.5.6.10-R3 — Auditoria abrangente (READ-ONLY)

**Data/hora:** 2026-12-15 (agente).  
**Escopo:** arquivo inteiro `974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl` — **nenhuma** edição no JSONL.  
**Snapshot:** contagem e linhas válidas no instante da varredura (sessão **ainda cresce** entre subfases).

### 10.1 Totais

| Métrica | Resultado |
|---------|-----------|
| Registros (linhas) | **2763** |
| JSONL válido | **2763/2763** |
| Linhas com project-ref **sem** segredo (metadado público) | **147** (aprox.) |
| Linhas na região do incidente só com menção a `ConsoleHost_history` (caminho) | **2723, 2724, 2725, 2728, 2731, 2732, 2734, 2736, 2737** — **NÃO SENSÍVEL** |

**Nota de deriva:** na R2 havia **2756** registros e **4** substrings URI; na R3 há **2763** registros e **1** substring URI estrita (**2746**). Novas linhas (**2757–2758**) trouxeram fragmentos grep; **2727** expõe **`PGPASSWORD=`** sem bater no regex URI estrito (possível escape JSON / forma heterogênea). **Revalidar imediatamente antes de qualquer saneamento.**

### 10.2 Inventário classificado (por registro)

| Registro | `role` | Tipo (A–E) | Ocorr. | Classificação | Motivo técnico (sem conteúdo) | Ação mínima |
|---------:|--------|------------|-------:|---------------|------------------------------|-------------|
| **2746** | assistant | **A** — URI Postgres pooler com segmento senha | **1** | **CONFIRMADA** | Regex URI `postgres.<ref>:<senha>@` | Substituir segmento senha por `***` |
| **2727** | assistant | **B/D** — atribuição `PGPASSWORD` + eco grep/histórico | **1** + contexto pooler | **CONFIRMADA** | Atribuição de senha de shell em resultado de ferramenta | Redigir **valor** após `PGPASSWORD=` → `***` |
| **2733** | assistant | **C/D** — fragmento URL-encoded do eco grep | **1** | **CONFIRMADA** | Prefixo codificado associado ao incidente 5.6.9 | Redigir substring sensível |
| **2742** | assistant | **C/D** — fragmentos codificados + colchetes (grep) | **4** + **4** | **CONFIRMADA** | Múltiplas linhas do histórico replicadas na saída da ferramenta | Redigir cada substring classificada |
| **2744** | assistant | **C/D** — fragmento codificado + colchetes | **1** + **1** | **CONFIRMADA** | Idem | Idem |
| **2757** | assistant | **C/D** — fragmento codificado + colchetes | **1** + **1** | **CONFIRMADA** | Nova desde R2 — eco de auditoria grep | Idem |
| **2758** | assistant | **C/D** — fragmento codificado + colchetes | **1** + **1** | **CONFIRMADA** | Idem | Idem |
| **2750** | assistant | **E** — menção URI / procedimento | — | **NÃO SENSÍVEL** | Texto com marcadores de omissão (`omitidas` / redação documental) | Nenhuma |
| **2723–2737** (exceto linhas acima) | user/assistant | **E** — caminho `ConsoleHost_history` | — | **NÃO SENSÍVEL** | Referência a arquivo, não valor de senha | Nenhuma |
| Demais **~147** refs `dbugchiwqwnrnnnsszel` | — | **E** | — | **NÃO SENSÍVEL** | Project-ref / URL pública Supabase | Nenhuma |

**Totais CONFIRMADOS (substituições mínimas):**

| Categoria | Substrings / atributos |
|-----------|-------------------------|
| **A** URI com senha | **1** |
| **B/D** `PGPASSWORD` | **1** valor |
| **C/D** fragmentos `P%40hms…` (contagem na linha) | **8** ocorrências em **5** registros |
| **C/D** fragmentos `[P@hms…]` | **6** ocorrências em **4** registros |

*(Contagens por substring na linha; uma linha pode exigir várias substituições pontuais.)*

### 10.3 Comparação dos planos

| | **Plano A** | **Plano B** | **Plano C** |
|---|-------------|-------------|-------------|
| **Escopo** | Só **A** (URI **2746**) | **A** + fragmentos **C/D** confirmados (**2733, 2742, 2744, 2757, 2758**) | **B** + **PGPASSWORD** (**2727**) + varredura final linha **2727** por URI escapada |
| **Registros tocados** | **1** | **6** | **7** |
| **Alterações estimadas** | **1** | **1 URI + ~14** fragmentos | **~16+** (incl. 1 `PGPASSWORD`) |
| **Risco perda de contexto** | Baixo | Baixo | Baixo (mantém registros; só trechos sensíveis) |
| **Risco residual** | **Alto** — senha/fragmentos permanecem | Médio — `PGPASSWORD` e URI escapada em **2727** | **Baixo** se pós-scan URI/`PGPASSWORD`=0 |
| **Validação** | **N/N** JSON; 0 URI cred; hashes inalterados | Idem + 0 `P%40hms` / `[P@hms` no arquivo | Idem + 0 `PGPASSWORD=` com valor |

### 10.4 Recomendação técnica

**Plano C** — proporcional e alinhado ao incidente: remove URI completa, fragmentos de grep e atribuição `PGPASSWORD`, preservando **2763** registros e mensagens intactas fora dos trechos redigidos.

**Frase de autorização sugerida (exemplo):**

`AUTORIZADO IA-A.5.6.10 ETAPA 3 — PLANO C, ARQUIVO 974993eb, 2763 REGISTROS (REVALIDAR CONTAGEM PRÉ-EDIÇÃO).`

### 10.5 Estado R3

| Item | Resultado |
|------|-----------|
| JSONL modificado | **Não** |
| Outras transcrições | **Não tocadas** |
| Operações Hosted | **Nenhuma** |

**Modo:** READ-ONLY — aguardar autorização humana específica para saneamento (Plano A, B ou C).

---

## 11. ETAPA 3 — Plano C (tentativa) — **interrompida sem edição**

**Data/hora:** 2026-12-15 (agente).  
**Autorização:** Plano C (revalidação imediata obrigatória).  
**Arquivo:** `974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl` — **inalterado**.

### 11.1 Pré-revalidação (resultado)

| # | Regra | Esperado (R3 / autorização) | Observado | Decisão |
|---|--------|----------------------------|-----------|---------|
| 1 | Arquivo existe | Sim | **Sim** | OK |
| 2 | Contagem de registros | **2763** (referência) | **2767** | **Falha — abortar** |
| 3 | JSONL válido | N/N | **2767/2767** | OK |
| 4–7 | Sete registros R3 + escopo fechado | Só **2727, 2733, 2742, 2744, 2746, 2757, 2758** | **Exposições em registros adicionais** | **Falha — abortar** |

**Contagens nos sete registros (padrões URI cred / `P%40hms` / `[P@hms` / `PGPASSWORD` — sem imprimir valores):**

| Registro | vs R3 | URI cred | `PGPASSWORD` (menções) | `P%40hms` | `[P@hms` |
|---------:|-------|----------|-------------------------|-----------|----------|
| 2727 | R3: PGPASSWORD + pooler | 0 | **2** | 0 | 0 |
| 2733 | R3: 1 enc | 0 | 0 | **1** | 0 |
| 2742 | R3: 4+4 | 0 | 0 | **3** | **3** |
| 2744 | R3: 1+1 | 0 | 0 | **1** | **1** |
| 2746 | R3: 1 URI | **1** | 0 | 0 | 0 |
| 2757 | R3: 1+1 | 0 | 0 | 0 | **1** |
| 2758 | R3: 1+1 | 0 | 0 | 0 | **1** |

**Deriva:** contagens de fragmentos em **2742** e ausência de `P%40hms` em **2757** diferem da tabela R3; **2727** ainda contém `PGPASSWORD` (regex estrito de valor variou). **Não** equivale à auditoria R3 estática.

### 11.2 Ocorrências **fora** dos sete registros autorizados (bloqueio)

Varredura ampla (`postgresql://…` com senha, `PGPASSWORD`, `P%40hms`, `[P@hms`) — registros **adicionais** com hit:

| Registro | `role` | Tipos detectados (contagem / flags) |
|---------:|--------|-------------------------------------|
| **2728** | assistant | `PGPASSWORD` (menções); contexto `ConsoleHost` |
| **2732** | assistant | idem |
| **2736** | assistant | idem |
| **2737** | assistant | idem |
| **2765** | assistant | fragmento codificado (**1**) |
| **2767** | user | `PGPASSWORD` (menções) — mensagem de autorização técnica |

**Conforme §3 do Plano C:** nova exposição / menções sensíveis **fora** do escopo dos sete registros → **interrupção sem editar**.

### 11.3 Execução e validação pós-edição

| Item | Resultado |
|------|-----------|
| Redações aplicadas | **0** |
| Registros tratados | **0** |
| Backup em claro | **Não criado** |
| Outros arquivos | Somente este `.md` (§11) |

### 11.4 Veredito ETAPA 3 Plano C

### **SANEAMENTO NÃO CONCLUÍDO — BLOQUEIO PRÉ-EDIÇÃO**

**Motivos:** (1) **2767 ≠ 2763** registros; (2) hits sensíveis em **2728, 2732, 2736, 2737, 2765, 2767**; (3) deriva de contagens vs R3 nos sete registros.

**Próximo passo (humano):** nova auditoria READ-ONLY (**R4**) sobre **2767** linhas; autorização ampliada listando **todos** os registros a tratar (possível **Plano C+** incluindo 2728, 2732, 2736, 2737, 2765 e tratamento documental de **2767**) **ou** exclusão explícita de falsos positivos em menções apenas nominais a `PGPASSWORD` sem valor.

**Sem operações Hosted.**

---

## 12. IA-A.5.6.10-R4 — Auditoria READ-ONLY integral

**Data/hora (agente):** 2026-12-15 / instante UTC do snapshot abaixo.  
**Modo:** READ-ONLY — **nenhuma** redação no JSONL.  
**Condição:** entre a tentativa Plano C (**2767** registros) e esta R4 o arquivo **cresceu** (**2774**); tratar como sessão **em evolução** — saneamento exige revalidação imediata pré-edição.

### 12.1 Integridade estrutural

| Campo | Valor |
|-------|--------|
| Caminho | `…\agent-transcripts\974993eb-ec6f-48ec-8ed1-a4255a21a9a7\974993eb-ec6f-48ec-8ed1-a4255a21a9a7.jsonl` |
| Bytes | **7 911 723** |
| Modificado (UTC) | **2026-12-16T00:32:09Z** |
| Registros (1 linha = 1 JSON) | **2774** |
| Linhas físicas no arquivo | **2775** (linha final vazia após último registro) |
| JSON válido | **2774/2774** |
| SHA-256 (arquivo integral) | `c52a61aab05aa2015bbce300858d675aea0300d641e81a162c4f7a9debac991` |

### 12.2 Varredura integral — resumo

| Categoria | Registros com ocorrência | Substrings / hits (tipos) |
|-----------|---------------------------|---------------------------|
| **A — CONFIRMADO** (credencial antiga Postgres / eco grep) | **8** | **1** URI pooler; **1** `$env:PGPASSWORD`; **~14** fragmentos codificados; **~6** fragmentos colchetes |
| **A — CONFIRMADO** (outros segredos — fora incidente pooler) | **5** | **6** JWT / chave estilo API em registros antigos da sessão |
| **B — SUSPEITA** | **5** | Literal de padrão `P%40hms` **sem** sufixo de senha (mensagens **2768–2772**) |
| **C — FALSO POSITIVO** | **11** | `PGPASSWORD` **nominal** (instruções, prompts, runbooks embutidos) |

**Padrões pesquisados:** URI `postgresql://postgres.<ref>:…@`, `$env:PGPASSWORD=…`, `PGPASSWORD=<valor>`, `P%40hms…`, `[P@hms…]`, `pg_dump` / `supabase db dump` com URI, JWT / `sk-…` (heurística).

### 12.3 Tabela por registro (incidente + referências históricas)

| Registro | `role` | Cat. | Tipo (quantidade) | Motivo técnico (sem valor) |
|---------:|--------|------|-------------------|---------------------------|
| **2727** | assistant | **A** | `ENV_PGPASSWORD` (1) | Atribuição PowerShell com valor no eco de ferramenta |
| **2728** | assistant | **C** | `PGPASSWORD` nominal (1) | Discute variável; sem atribuição com valor |
| **2732** | assistant | **C** | nominal (1) | Idem |
| **2733** | assistant | **A** | fragmento codificado (1) | Eco grep histórico |
| **2736** | assistant | **C** | nominal (2) | Texto procedimental |
| **2737** | assistant | **C** | nominal (1) | Idem |
| **2742** | assistant | **A** | codificado (4) + colchetes (4) | Saída grep com múltiplas linhas do histórico |
| **2744** | assistant | **A** | codificado (1) + colchetes (1) | Idem |
| **2746** | assistant | **A** | URI Postgres (1) | URI com segmento senha |
| **2757** | assistant | **A** | codificado (1) + colchetes (1) | Eco auditoria grep |
| **2758** | assistant | **A** | codificado (1) + colchetes (1) | Idem |
| **2765** | assistant | **A** | codificado (1) | Fragmento grep |
| **2767** | user | **C** | nominal (2) | Mensagem de autorização técnica |
| **2768** | assistant | **B** | literal padrão `P%40hms` (1) | Meta-relatório; sem sufixo no regex estrito |
| **2769** | assistant | **B** | literal padrão (1) | Idem |
| **2770** | assistant | **B** | literal padrão (1) | Idem |
| **2771** | assistant | **B/C** | literal padrão (4) | Eco tabela; provável **C** após revisão humana |
| **2772** | assistant | **C** | `PGPASSWORD` nominal (3) | Instruções de classificação |
| **2774** | user | **C** | nominal (3) | Prompt R4 |

**Outros registros A (não pooler):** **1668**, **2232–2234**, **2236** — JWT/chave API (legado da sessão).

### 12.4 Comparação R3 / §11

| Aspecto | R3 (§10) | R4 (§12) |
|---------|----------|----------|
| Registros | 2763 | **2774** (+11) |
| URI com senha | 1 (**2746**) | **1** (**2746**) |
| Fragmentos grep | 2733, 2742, 2744, 2757, 2758 | **+2765**; **2742** = **4+4** (§11 tinha 3+3) |
| `PGPASSWORD` valor | **2727** | **2727** (`$env:PGPASSWORD`) |
| §11 “fora do escopo” | 2728, 2732, 2736, 2737, 2767 | Reclassificados **C** (nominal); **2765** = **A** |

### 12.5 Escopo recomendado (não autorizado)

**Bloco 1 (incidente):** **2727, 2733, 2742, 2744, 2746, 2757, 2758, 2765**.  
**Bloco 2 (humano):** **2768–2772** — só redigir se revisão exigir.  
**Bloco 3 (opcional):** **1668, 2232–2236** — JWT/API.  
**Pré-requisito:** re-scan com **2774** registros ou contagem equivalente no instante da edição.

### 12.6 Riscos residuais

Sessão ativa; classificação automática parcial; JWT legado; nuvem Cursor.

### 12.7 Veredito R4

### **EXPOSIÇÕES CONFIRMADAS — NOVA AUTORIZAÇÃO NECESSÁRIA**

Saneamento **não** executado. Aguardar autorização explícita (bloco 1 ± 2–3) + revalidação pré-edição.

**Sem operações Hosted.**

---

## 13. Investigação READ-ONLY de JWT/API — R5 (Bloco 3)

**Data:** 2026-12-15  
**Escopo:** registros **1668**, **2232–2236** do JSONL `974993eb-…` (snapshot R4: arquivo com **2774** registros; **não recontado** nesta subfase — foco nos seis registros).  
**Modo:** READ-ONLY — **sem** saneamento, **sem** decode de payload JWT no relatório, **sem** testes externos.

### 13.1 Escopo analisado

| Registro | `role` | Tamanho (chars) | Artefatos detectados (tipo / contagem) | Contexto inferido (palavras-chave) |
|---------:|--------|----------------:|----------------------------------------|-----------------------------------|
| **1668** | assistant | 4626 | JWT estrutural (**2**); comprimento ~208 cada | `tool_io`, `env_config`, menção `anon`, `VITE_SUPABASE` |
| **2232** | assistant | 822 | JWT (**1**); ~208 | `tool_io`, `login_flow`; ref. projeto `dbugchiwqwnrnnnsszel` |
| **2233** | assistant | 618 | JWT (**1**); ~208 | Idem |
| **2234** | assistant | 611 | JWT (**1**); ~208 | Idem |
| **2235** | assistant | 1778 | **Nenhum** JWT/`sk-` na linha | `login_flow`, `env_config`, `anon`, ref. projeto |
| **2236** | user | 447 | JWT (**1**); ~196 | Mensagem de usuário; ref. projeto |

**Ausências relevantes:** em **nenhum** dos seis registros há menção estrutural a `service_role`, `SUPABASE_SERVICE_ROLE`, nem padrão `sk-…` (OpenAI) na varredura heurística.

### 13.2 Classificação técnica (A1–A5)

| Registro | Classe | Provedor / serviço | Completude | Uso provável | Evidência de rotação/revogação (repo + auditorias) |
|---------:|--------|-------------------|------------|--------------|---------------------------------------------------|
| **1668** | **A2** | Supabase **anon / publishable** (JWT HS256 típico de chave cliente) | Aparenta **completo** (comprimento estável ~208) | Configuração `VITE_*` / exemplo de env em saída de ferramenta | **Nenhuma** documentada para anon/JWT; rotação **somente** de senha `postgres` (5.6.9) **não** invalida anon key |
| **2232** | **A2** | Supabase cliente (projeto produção ref.) | **Completo** (~208) | Eco de depuração de **login** (rede/console) | Idem |
| **2233** | **A2** | Idem | **Completo** | Idem | Idem |
| **2234** | **A2** | Idem | **Completo** | Idem | Idem |
| **2235** | **A5 → C** | — | Sem token na linha | Discussão de fluxo / env | N/A |
| **2236** | **A1** (provável) ou **A2** | Supabase auth (sessão ou chave curta) | JWT **completo** (~196, menor que anon típico) | Colagem pelo **usuário** | Idem |

**Nota:** comprimento ~208 alinha-se a **chave anon** JWT do ecossistema Supabase; ~196 em mensagem **user** é **mais compatível** com **token de sessão/acesso** (A1) do que com service_role (não observado).

### 13.3 Tabela de riscos (sem valores)

| ID | Registro | Risco | Justificativa |
|----|---------:|-------|----------------|
| B3-1668 | 1668 | **INDETERMINADO** | Chave **pública por desenho** no frontend; ainda assim exposição persistente em transcrição |
| B3-2232 | 2232 | **INDETERMINADO** | Anon key em contexto de erro de login; não eleva a service_role |
| B3-2233 | 2233 | **INDETERMINADO** | Idem |
| B3-2234 | 2234 | **INDETERMINADO** | Idem |
| B3-2235 | 2235 | **MITIGADO (contexto)** | Sem material secret na linha |
| B3-2236 | 2236 | **ALTO** | Token provável de **sessão/usuário**; expiração/revogação **não** comprovada localmente |

### 13.4 Evidências de rotação / revogação

| Fonte | Achado |
|-------|--------|
| `FASE_IA_A5_6_9` | Rotação da senha **Postgres** — **não** cobre JWT/anon/service_role |
| Demais auditorias 5.6.x | **Sem** registro de rotação de JWT Secret ou anon key do projeto `dbugchiwqwnrnnnsszel` |
| Teste de validade | **Não realizado** (proibido) |

### 13.5 Busca complementar no repositório FitCoach.IA (READ-ONLY)

| Categoria | Achado (sem valores) |
|-----------|----------------------|
| `env.example` / `env.example.txt` | Placeholders `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`; menção Edge `SUPABASE_ANON_KEY` |
| Padrão `eyJhbGci` (JWT) | Presente em **`.env`**, **`.env.local.backup`**, guias `docs/*`, SQL cron legado, scripts de exemplo — **arquivos locais/documentação**; tratar como risco operacional separado da transcrição |
| `service_role` no código TS | Uso em **Edge Functions** via variáveis de ambiente (`_shared/auth`, webhooks) — **leitura de env**, não valores embutidos na transcrição Bloco 3 |
| `.gitignore` | **Sem** entrada explícita `.env` encontrada na busca rápida — revisar risco de commit acidental |

### 13.6 Ações administrativas recomendadas (humano — fora do agente)

| Prioridade | Ação | Motivo |
|------------|------|--------|
| P1 | Avaliar mensagem **2236** como possível **token de sessão**; considerar invalidação via **JWT Secret** / logout global no painel Supabase | Risco **ALTO** A1 |
| P2 | Decidir se **anon key** (2232–2234, 1668) exige **roll** no Dashboard | Geralmente **pública**; roll opcional por higiene |
| P3 | Confirmar **`.env`** / backups locais **fora** do Git e sem cópia em canais públicos | Achado repo |
| P4 | Na eventual redação Bloco 3: substituir JWT por `***` sem alterar contexto de depuração | Saneamento transcrição |

### 13.7 Risco residual

- Tokens na transcrição Cursor + possível sync na nuvem.  
- **Nenhuma** evidência de **service_role** no Bloco 3 — risco crítico **A3 não confirmado** nestes registros.  
- Rotação Postgres **não** mitiga JWT/anon documentados aqui.

### 13.8 Recomendação de tratamento por ocorrência

| Registro | Tratamento recomendado |
|---------:|------------------------|
| 1668, 2232–2234 | Redação opcional (higiene); roll anon **opcional** no Dashboard |
| 2235 | Nenhum |
| 2236 | Redação prioritária; revisão de sessão ativa / JWT Secret |

### 13.9 Veredito R5

| Âmbito | Veredito |
|--------|----------|
| **1668, 2232–2234** | **RISCO INDETERMINADO — EVIDÊNCIAS INSUFICIENTES** (A2; chave cliente publicável) |
| **2235** | **RISCO MITIGADO — REVOGAÇÃO OU ROTAÇÃO COMPROVADA** *(interpretação: sem segredo na linha)* |
| **2236** | **RISCO ALTO — TOKEN OU API KEY SEM EVIDÊNCIA DE REVOGAÇÃO** |
| **Consolidado Bloco 3** | **RISCO ALTO — TOKEN OU API KEY SEM EVIDÊNCIA DE REVOGAÇÃO** *(por 2236 + persistência de JWT anon em 1668/2232–2234; **sem** confirmação de service_role)* |

**Não** se aplica: **RISCO CRÍTICO — CREDENCIAL PRIVILEGIADA SEM EVIDÊNCIA DE REVOGAÇÃO** (service_role **não** identificado nestes registros).

### 13.10 Encerramento R5

- JSONL **não alterado**; demais transcrições **não alteradas**.  
- **Nenhum** valor de credencial neste relatório.  
- **Sem** Hosted, SQL, chamadas externas, rotação/revogação, commit, push ou deploy.  
- **Bloco 1 / Bloco 2:** saneamento **não** iniciado.

**Aguardar revisão humana** para redação Bloco 3 e/ou ações no painel Supabase.

---

## 14. Auditoria READ-ONLY de exposição em arquivos locais — R6

**Data:** 2026-12-15  
**Modo:** READ-ONLY — nenhum arquivo, Git ou config alterado; **nenhum** segredo exibido.

### 14.1 Inventário de arquivos

| Caminho | Existe | Bytes | Modificado (UTC/local do FS) | Chaves / tipos (nomes apenas) | JWT no arquivo (linhas) | Placeholder? | Classe R6 | Risco |
|---------|:------:|------:|------------------------------|------------------------------|-------------------------|--------------|-----------|-------|
| `.env` | Sim | 454 | 2026-03-13 | `SUPABASE_URL`, **`SUPABASE_SERVICE_ROLE_KEY`**, `GEMINI_API_KEY`, `VITE_GEMINI_API_KEY`, … | **1** (~219 chars) | Parcial | **R1** (service_role + API) | **Crítico** |
| `.env.local` | Sim | 677 | 2026-12-06 | `VITE_SUPABASE_*`, `VITE_GEMINI_API_KEY` | **1** (~208) | Não | **R2** + **R4** (anon) | Médio (local) |
| `.env.local.backup` | Sim | 532 | 2026-03-13 | `VITE_SUPABASE_*`, `VITE_GEMINI_API_KEY` | **1** (~208) | Não | **R1** + **R4** | **Alto** (Git) |
| `env.example` | Sim | 4529 | 2026-12-06 | `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, … | 0 | **Sim** | **R3** | Baixo |
| `env.example.txt` | Sim | 1986 | 2026-03-13 | Idem / legado | 0 | **Sim** | **R3** | Baixo |

**Outros rastreados (docs/SQL):**

| Caminho | JWT-like | Placeholder? | Git rastreado | Classe |
|---------|----------|--------------|---------------|--------|
| `docs/EXEMPLO_COM_CREDENCIAIS.ps1` | **2** | Não detectado | **Sim** | **R1 / R5** |
| `docs/SCRIPT_TESTE_WEBHOOK.ps1` | 1 | Sim | Sim | **R3** |
| `supabase/atualizar_cron_com_valores_reais.sql` | 2 | Sim (`SUA_…`) | Sim | **R3** (template) |

### 14.2 Auditoria Git (READ-ONLY)

| Arquivo | Rastreado (`git ls-files`) | Ignorado (`check-ignore`) | Histórico (`git log --oneline` count) |
|---------|:--------------------------:|:-------------------------:|:-------------------------------------:|
| `.env` | **Sim** | **Não** | **3** commits (incl. *Initial commit* 2025-10-27) |
| `.env.local` | Não | **Sim** (`*.local` linha 13) | — |
| `.env.local.backup` | **Sim** | **Não** | **3** commits |
| `env.example` | Sim | Não | (não contado nesta subfase) |
| `env.example.txt` | Sim | Não | — |

**`.gitignore`:** contém `*.local` — cobre **`.env.local`**; **não** lista `.env` nem `.env.local.backup`.

**Remote:** `origin` → `https://github.com/Paulhenriquems7054/FitCoach.IA.git` (branch `main` + `origin/main`). **Não** foi feito `fetch`/`push`; histórico remoto **pode** conter os mesmos blobs se houve push anterior.

**Divergência:** arquivos com credencial real (`.env`, `.env.local.backup`, possivelmente `EXEMPLO_COM_CREDENCIAIS.ps1`) **rastreados** apesar de expectativa operacional de segredo fora do Git.

### 14.3 `.env.local.backup`

- **Cópia** de config cliente (`VITE_*` + anon JWT).  
- **Rastreada** no Git (mesmo histórico que `.env` em parte).  
- **Risco:** anon key **R4** no papel, mas **R1** pelo versionamento; histórico não apagado por rotação Postgres.

### 14.4 Registro **2236** (transcrição — investigação complementar)

| Aspecto | Achado (sem valor) |
|---------|-------------------|
| Contexto | Mensagem **`user`**; registro anterior (**2235**) em **`login_error_context`** |
| Artefato | **1** JWT estrutural, comprimento **~196** |
| Associação | Ref. produção `dbugchiwqwnrnnnsszel`; **sem** flags `access_token`/`Bearer` no texto |
| vs arquivos locais | **≠** comprimentos típicos em `.env.local` (**~208** anon) ou `.env` (**~219** service) — **não** evidencia cópia direta desses arquivos |
| Fluxo provável | **A1** — token de sessão/colagem em depuração de login (alinhado à R5) |
| Expiração / revogação | **Nenhuma** evidência local; **validade atual não comprovável** sem serviço (proibido testar) |
| Outros arquivos | **Não** localizado o mesmo comprimento **196** nos três `.env*` analisados |

### 14.5 Evidências de rastreamento histórico

- `.env` presente desde commit inicial documentado (**ee2a068**, 2025-10-27) e commits subsequentes (**6c52d13**, **227eabe**, etc.).  
- `.env.local.backup` com histórico sobreposto (commits **0cca914**, **227eabe**, **6c52d13**).  
- **Implicação:** `SUPABASE_SERVICE_ROLE_KEY` e chaves associadas **podem persistir** em objetos Git antigos mesmo após edição local atual.

### 14.6 Classificação consolidada (R1–R5)

| Alvo | Classificação |
|------|----------------|
| `.env` (`SUPABASE_SERVICE_ROLE_KEY`, `GEMINI_*`) | **R1** |
| `.env.local.backup` (anon) | **R1** (Git) / **R4** (tipo de material) |
| `.env.local` | **R2** |
| `env.example` / `env.example.txt` | **R3** |
| `docs/EXEMPLO_COM_CREDENCIAIS.ps1` | **R1** suspeita (JWT sem placeholder) |
| Registro 2236 | **R5** (validade) / exposição em transcrição (R5 §13) |

### 14.7 Recomendações de contenção (humano — fora do agente)

1. **Git / GitHub:** remover `.env`, `.env.local.backup` e scripts com JWT real do índice; **rotacionar** `service_role`, JWT Secret e chaves Gemini; avaliar `git filter-repo` / suporte GitHub para histórico (não executado aqui).  
2. **`.gitignore`:** planejar inclusão `.env`, `.env*.backup`, padrões `*.env` ( **não** alterado nesta fase).  
3. **Painel Supabase:** roll **service_role** (prioridade) independentemente da rotação da senha Postgres.  
4. **2236:** tratar como token de sessão potencialmente válido até prova em contrário.  
5. **Transcrição:** saneamento Bloco 3 separado (não iniciado).

### 14.8 Riscos residuais

- Repositório remoto com histórico de **service_role**.  
- Múltiplas cópias locais (`.env`, backup, transcript, Cursor).  
- `EXEMPLO_COM_CREDENCIAIS.ps1` rastreado com JWT-like sem placeholder.

### 14.9 Veredito R6

### **CREDENCIAL RASTREADA NO GIT — CONTENÇÃO NECESSÁRIA**

Evidência: `.env` com **`SUPABASE_SERVICE_ROLE_KEY`** rastreado + histórico de commits + remote configurado; `.env.local.backup` rastreado; script de exemplo com JWT-like rastreado.

### 14.10 Encerramento R6

- Arquivos originais **inalterados**; histórico Git **inalterado**.  
- **Nenhum** segredo neste relatório; **sem** Hosted, chamadas externas, rotação, commit ou push.  
- **Bloco 1 / Bloco 2 (transcrição):** saneamento **não** iniciado.

**Aguardar revisão humana.**

---

## 15. Plano de contenção e remediação — R7

**Data:** 2026-12-15  
**Base:** achados R6 (§14) + auditoria Git/consumidores (READ-ONLY).  
**Modo:** auditoria READ-ONLY; **única** escrita autorizada: este relatório (§15). Sem Git de escrita, painéis ou credenciais.

### 15.1 Auditoria Git (sem `fetch`, sem exibir blobs)

| Artefato | Introduzido (commit / data) | Commits que o tocam (count) | No índice atual | Ancestral de `origin/main`? |
|----------|----------------------------|----------------------------|-----------------|-----------------------------|
| `.env` | **ee2a068** — 2025-10-27 *Initial commit* | **3** (ee2a068, 6c52d13, 227eabe) | **Sim** | **Sim** (`merge-base` exit 0) |
| `.env.local.backup` | **6c52d13** — 2025-11-29 | **3** (+ **0cca914** 2025-12-30) | **Sim** | **Sim** (posterior a ee2a068) |
| `docs/EXEMPLO_COM_CREDENCIAIS.ps1` | **bd05b3a** — 2025-12-03 | **1** (criação) | **Sim** | **Sim** |

**Branches locais:** `main` @ **71281b4**; `remotes/origin/main` @ **71281b4**.  
**Sincronização local com ref remota disponível:** `0` ahead / `0` behind (`rev-list --left-right origin/main...main`).  
**Interpretação:** o histórico que contém `.env` desde o *initial commit* **está na linha** de `origin/main` **conhecida localmente** — **forte indício** de que os blobs **foram ou podem ter sido publicados** no push que alcançou `71281b4`. **Não** confirma exposição pública do repositório GitHub (visibilidade do repo não auditada aqui).

**Commits `.env` (metadados):**

| Hash (curto) | Data | Mensagem (resumo) |
|--------------|------|-------------------|
| ee2a068 | 2025-10-27 | Initial commit NUTRI.IA |
| 6c52d13 | 2025-11-29 | GIFs grupos musculares |
| 227eabe | 2025-12-24 | B2B2C trial / paywall |

### 15.2 Mapeamento de consumidores (somente referências, sem valores)

| Variável / família | Onde é lida (código) | Papel |
|--------------------|----------------------|--------|
| **`SUPABASE_SERVICE_ROLE_KEY`** | `supabase/functions/cakto-webhook`, `stripe-webhook`, `check-subscription-renewals`, `send-email`, `supabase/functions/_shared/auth.ts` | Edge (Deno `Deno.env.get`) — **privilegiada** |
| **`SUPABASE_URL` / `SUPABASE_ANON_KEY`** | Edges (`_shared/auth`, webhooks); painel injeta no deploy | Backend serverless |
| **`VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY`** | `services/supabaseService.ts` (`import.meta.env`) | Frontend cliente |
| **`GEMINI_API_KEY` / `VITE_GEMINI_API_KEY`** | `.env` rastreado (R6); `chatbot/vite.config.ts`; `vite.config.ts` (stubs vazios no app principal); `scripts/check-config.js`; `services/geminiService` / `assistantService` (via env em runtime) | Dev / chatbot / IA cliente |
| **`SUPABASE_SECRET_KEY`** | — | **Não** referenciado no repositório (somente nomenclatura legada em docs) |
| **JWT (sessão)** | Transcrição reg. **2236** (§13–14) | **Não** consumido pelo repo; risco de sessão de usuário |

**Distinção:** o código **lê variáveis de ambiente**; credenciais **efetivas** aparecem em **`.env`**, **`.env.local.backup`** e scripts **versionados** (R6), não hardcoded em `services/*.ts` (exceto mensagens de diagnóstico que **truncam** chaves em `supabaseService.ts` — revisar separadamente).

### 15.3 Auditoria `.gitignore` e proposta (não aplicada)

| Regra atual | Efeito |
|-------------|--------|
| `*.local` | Ignora **`.env.local`** apenas |
| **Ausente** | `.env`, `.env.*`, `*.backup`, `backup_supabase.sql` |

**Proposta futura (humano aplica em fase dedicada):**

```gitignore
# Secrets — proposta R7 (NÃO aplicada nesta fase)
.env
.env.*
!.env.example
!env.example
!env.example.txt
*.env.local.backup
.env.local.backup
backup_supabase.sql
**/backup_supabase.sql
```

**Risco:** `!.env.example` evita ignorar templates; validar que nenhum template contenha JWT real.

### 15.4 Plano de remediação (ações humanas — ordem sugerida)

#### A. Contenção Supabase

| # | Objetivo | Dependências | Risco op. | Pré-requisitos | Conclusão | Auth. humana |
|---|----------|--------------|-----------|----------------|-----------|--------------|
| A1 | **Rotacionar `service_role`** no Dashboard (`dbugchiwqwnrnnnsszel`) | Acesso admin projeto | Quebra webhooks/cron até atualizar secrets Edge | Inventário Edges | Novas chaves só em secrets Supabase; Edges respondem | **Sim** |
| A2 | **Atualizar secrets** `SUPABASE_SERVICE_ROLE_KEY` nas Edge Functions deployadas | A1 | Downtime billing/webhook | `supabase secrets set` / painel | Logs webhook sem 401 | **Sim** |
| A3 | **Rotacionar JWT Secret** (invalida sessões / tokens tipo 2236) | A1 | Logout global usuários | Janela comunicada | Sessões antigas rejeitadas | **Sim** |
| A4 | Avaliar roll **anon key** (opcional) | A3 | Rebuild frontend se chave mudar | `.env.local` atualizado | App cliente autentica | Opcional |

#### B. Contenção Gemini

| # | Objetivo | Dependências | Risco op. | Pré-requisitos | Conclusão | Auth. humana |
|---|----------|--------------|-----------|----------------|-----------|--------------|
| B1 | Revogar/rotar chaves **Google AI Studio** expostas em `.env` | Console Google Cloud / AI Studio | Falha IA local até novo `.env` | Listar projetos GCP usados | Chave antiga inválida | **Sim** |
| B2 | Consolidar uso: **uma** chave por ambiente fora do Git | B1 | — | `GEMINI_API_KEY` só em `.env.local` ignorado | `npm run dev` / chatbot OK | **Sim** |

#### C. JWT sessão registro **2236**

| # | Objetivo | Dependências | Risco op. | Pré-requisitos | Conclusão | Auth. humana |
|---|----------|--------------|-----------|----------------|-----------|--------------|
| C1 | Tratar token **~196** como **sessão possivelmente válida** até A3 | R5 §13 | Baixo se A3 feito | A3 JWT Secret | Não depender de teste do token | **Sim** |
| C2 | Redação na transcrição (Bloco 3) | Autorização saneamento | — | Plano transcrição separado | Reg. 2236 sem JWT | **Sim** |

#### D. Remoção do rastreamento Git (working tree futuro)

| # | Objetivo | Dependências | Risco op. | Pré-requisitos | Conclusão | Auth. humana |
|---|----------|--------------|-----------|----------------|-----------|--------------|
| D1 | `git rm --cached .env .env.local.backup` | A1–B1 (rotação feita) | Commit sem arquivo; local mantém cópia | Backup offline **criptografado** fora do repo | `git ls-files` sem `.env` | **Sim** |
| D2 | Substituir `docs/EXEMPLO_COM_CREDENCIAIS.ps1` por versão **só placeholders** ou mover para `docs/` ignorado | Revisão conteúdo | — | D1 | Arquivo sem JWT real no índice | **Sim** |
| D3 | Aplicar proposta `.gitignore` (§15.3) | D1 | — | PR dedicado | `check-ignore` cobre `.env` | **Sim** |

#### E. Limpeza histórico Git remoto (se necessário)

| # | Objetivo | Dependências | Risco op. | Pré-requisitos | Conclusão | Auth. humana |
|---|----------|--------------|-----------|----------------|-----------|--------------|
| E1 | Confirmar se repo GitHub é **público** ou teve forks | — | — | UI GitHub | Decisão go/no-go limpeza | **Sim** |
| E2 | `git filter-repo` / BFG para expurgar `.env`, `.env.local.backup`, `EXEMPLO…` | A1–B1 rotacionado; D1 | **Alto** — reescreve histórico; force push | Backup clone; coordenação equipe | `git log -p -- .env` vazio em clone fresco | **Sim** |
| E3 | `git push --force-with-lease` após E2 | E2 | Colaboradores desalinhados | Aviso equipe | `origin/main` sem blobs antigos (verificação amostral) | **Sim** |

**Nota:** rotação **sem** E2 **não** remove segredos do histórico público — apenas invalida credenciais.

#### F. Verificação posterior

| # | Objetivo | Método | Conclusão |
|---|----------|--------|-----------|
| F1 | Repo limpo | Clone novo + `git grep eyJ` em paths sensíveis (sem imprimir) | 0 hits em tracked |
| F2 | GitHub | Secret scanning / dependabot alerts (manual) | Sem alertas abertos |
| F3 | Transcrição | Reauditoria R4/R6 pós-saneamento Blocos 1–3 | 0 URI/`PGPASSWORD`/JWT confirmados |
| F4 | Operacional | Smoke webhook Cakto/Stripe staging | 200 + idempotência |

#### G. Evidências e recuperação

| # | Objetivo | Ação |
|---|----------|------|
| G1 | Preservar prova do incidente | Manter §6–§15 deste relatório; hashes Git (SHAs acima) **sem** conteúdo |
| G2 | Recuperação repo | Tag `pre-secret-purge-YYYYMMDD` antes de E2; documentar procedimento de clone |
| G3 | Não usar `backup_supabase.sql` no Git | Confirmar untracked; manter fora do índice |

### 15.5 Riscos residuais

- Histórico **já em `origin/main`** até commits antigos.  
- Forks/clones terceiros **fora de controle**.  
- `.env` local ainda contém **service_role** até rotação.  
- Transcrição Cursor + **2774+** registros (Blocos 1–2 pendentes).  
- `supabaseService.ts` pode logar **prefixos** de chaves em erros de config.

### 15.6 Veredito R7

### **PLANO DE CONTENÇÃO PREPARADO — AÇÃO HUMANA NECESSÁRIA**

Investigação **suficiente** para executar remediação em fases **A → B → D → E (se público) → F**, sem iniciar saneamento de transcrição Blocos 1/2 nesta etapa.

### 15.7 Encerramento R7

- **Alterado** somente este arquivo (`§15`); `.env`, `.gitignore`, código e transcrição JSONL **inalterados**.  
- **Nenhuma** escrita Git (sem commit/stash/index); **nenhuma** credencial exibida.  
- **Sem** Hosted, Google Cloud, testes de auth, rotação, commit, push ou deploy.  
- **Transcrição Blocos 1/2:** não iniciada.

**Aguardar revisão humana e autorização por fase (A1, D, E, saneamento JSONL).**

---

## 16. Preparação operacional da contenção Supabase — A1

**Data:** 2026-12-15  
**Projeto:** `dbugchiwqwnrnnnsszel` (desenvolvimento e produção compartilhados — **qualquer ação no Hosted impacta produção**).  
**Modo:** READ-ONLY; **única** escrita: esta seção. Sem Dashboard, SQL remoto, secrets, deploy, rotação ou alteração de `.env`/código/Git.

### 16.1 Identificação técnica da credencial comprometida

#### Escopo A1 (contenção Supabase privilegiada)

| Item | Conclusão (sem valores) |
|------|-------------------------|
| **Variável exposta (Git)** | **`SUPABASE_SERVICE_ROLE_KEY`** no arquivo **`.env`** rastreado (R6 §14; histórico desde *initial commit*). |
| **Variáveis Supabase no mesmo `.env`** | **`SUPABASE_URL`** (lista de nomes local, READ-ONLY). **Não** há `VITE_SUPABASE_*` nem `SUPABASE_ANON_KEY` nesse arquivo — anon/publicável em **`.env.local`** / **`.env.local.backup`** (contenção **separada**, classe R4). |
| **Tipo de material (classe)** | **A — `service_role` legada (JWT API key)** — alinhado ao nome da variável, documentação do repo (`GUIA_CONFIGURACAO_PRODUCAO.md`: chave *service_role* em Settings → API) e metadado R6 ( **1** JWT estrutural no `.env`, comprimento **~219** caracteres, distinto do anon **~208** em `.env.local*`). |
| **B — Secret key moderna (`sb_secret_…`)** | **Não** referenciada no código nem nas variáveis do `.env` auditado; **nenhum** `SUPABASE_SECRET_KEY` no repositório. Migração para secret keys seria **projeto de código + painel**, não troca 1:1 nesta base. |
| **C — `anon` / publishable** | Exposta em **`.env.local.backup`** (Git) e **`.env.local`** (ignorado); **não** é o alvo principal de A1, mas **não** é intercambiável com `service_role`. |
| **D — JWT signing secret** | **Não** aparece em arquivos `.env*` listados na R6; reside apenas no **painel** Supabase. Rotação do JWT Secret é **ação distinta** (invalida anon/service_role **e** sessões). |
| **E — JWT de sessão de usuário** | Transcrição reg. **2236** (~196 chars, R5/R6) — **não** substitui `service_role`; mitigação correlata = rotação JWT Secret / logout global (**fase R7 A3**, fora da rotação só de service_role). |

**Credencial prioritária para A1:** **`SUPABASE_SERVICE_ROLE_KEY` (tipo A)** associada ao projeto `dbugchiwqwnrnnnsszel`, copiada no `.env` versionado e potencialmente em clones/forks do histórico Git.

**Não intercambiáveis:** usar anon no lugar de service_role quebra o modelo de segurança; usar service_role no frontend (Vite) bypassa RLS; JWT signing secret não é passável ao `createClient` como API key.

### 16.2 Inventário de consumidores

#### 16.2.1 Edge Functions (`supabase/functions/`)

| Componente | Variáveis (nomes) | Finalidade | Privilégio | Dep. | Impacto rotação | Validação futura |
|------------|-------------------|------------|------------|:----:|:---------------:|------------------|
| **`_shared/auth.ts`** → `createServiceClient()` | `SUPABASE_URL`, **`SUPABASE_SERVICE_ROLE_KEY`** | Cliente `supabase-js` com papel **service_role** (bypass RLS) | Administrativo | Obrig. | **Alto** | Smoke com JWT de usuário + operação que toca tabela restrita |
| **`_shared/auth.ts`** → `requireAuthenticatedUser()` | `SUPABASE_URL`, **`SUPABASE_ANON_KEY`** | Validar JWT do usuário | Usuário | Obrig. | **Médio** *(se só service_role for rotacionada)* | Login + invoke `ai-proxy` |
| **`ai-proxy`** | Via `createServiceClient` + anon auth | BYOK Gemini, rate limit RPC, gate aluno | Admin + usuário | Obrig. | **Alto** | POST autenticado; códigos rate/BYOK |
| **`ai-byok-credential`** | Idem | CRUD credencial BYOK cifrada | Admin + usuário | Obrig. | **Alto** | upsert/status/revoke |
| **`platform-provision-gym-admin`** | Idem | `auth.admin.createUser`, vínculo owner academia | **Administrativo crítico** | Obrig. | **Alto** | Provisionamento Super Admin (staging controlado) |
| **`cakto-webhook`** | `SUPABASE_URL`, **`SUPABASE_SERVICE_ROLE_KEY`** (módulo) | Billing Cakto, RPC/trusted mutations | Administrativo | Obrig. | **Alto** | Webhook teste/idempotência |
| **`stripe-webhook`** | `SUPABASE_URL`, **`SUPABASE_SERVICE_ROLE_KEY`** | Billing Stripe | Administrativo | Obrig. | **Alto** | Evento teste Stripe |
| **`check-subscription-renewals`** | `SUPABASE_URL`, **`SUPABASE_SERVICE_ROLE_KEY`**, `RENEWAL_CHECK_TOKEN` | Cron renovações Cakto | Administrativo | Obrig. | **Alto** | POST com Bearer `RENEWAL_CHECK_TOKEN` |
| **`send-email`** | **`SUPABASE_SERVICE_ROLE_KEY`**, `SEND_EMAIL_INTERNAL_SECRET` | Auth interna (Bearer **igual** à service_role **ou** header secreto) | Administrativo | Opc. SR / obrig. secret | **Médio–Alto** | 401 sem auth; **não** usar SR no cliente |
| **`create-checkout-session`** | Service client + `STRIPE_SECRET_KEY`, `APP_URL`; auth via anon | Plano + Stripe checkout | Usuário + admin DB | Obrig. | **Alto** | Checkout E2E |
| **`get-checkout-session`** | `SUPABASE_ANON_KEY` (auth), `STRIPE_SECRET_KEY` | Status sessão Stripe | Usuário | Obrig. SR **não** | **Baixo** para SR | Pós-pagamento |
| **`_shared/*` (cors, byok, stripe)** | `APP_URL`, `AI_CREDENTIALS_*`, etc. | Auxiliar | Variado | — | **Baixo** para SR | — |

**Funções sem `SUPABASE_SERVICE_ROLE_KEY` direto:** apenas consumo indireto via `_shared` quando aplicável.

#### 16.2.2 Frontend e serviços cliente (não devem usar service_role)

| Componente | Variáveis | Privilégio | Impacto rotação SR |
|------------|-----------|------------|-------------------|
| **`services/supabaseService.ts`** | `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` | Público/cliente | **Nenhum** *(se apenas SR rotacionar)* |
| **`services/aiGatewayService.ts`** | invoke `ai-proxy` com sessão usuário | Usuário | Indireto se Edge falhar |
| **`services/byokCredentialService.ts`** | invoke `ai-byok-credential` | Usuário | Idem |
| **`services/stripeCheckoutService.ts`** | invoke checkout functions | Usuário | Idem |
| **`services/platformProvisionService.ts`** | invoke `platform-provision-gym-admin` | Super Admin | Idem |

#### 16.2.3 Outros repositório (não Edge)

| Componente | Uso `SUPABASE_SERVICE_ROLE_KEY` | Notas |
|------------|-----------------------------------|--------|
| **`server/`** | **Não** referenciado | — |
| **`scripts/`** | **Não** referenciado | — |
| **Docs / exemplos** | Nome da variável em guias deploy | Sem valores embutidos operacionais |
| **`docs/CODIGO_WEBHOOK_LIMPO.ts`** | Referência didática | Não é deploy automático |
| **`.env` local (dev)** | Contém **`SUPABASE_SERVICE_ROLE_KEY`** (nomes confirmados READ-ONLY) | **Risco operador**: scripts manuais/CLI podem usar cópia local; **não** commitar após remediação D (R7) |
| **Cron SQL** (`supabase/atualizar_cron_*.sql`, templates) | Placeholder `SUA_SERVICE_ROLE_KEY_AQUI` | **Pendência Hosted**: job `pg_net` em produção pode usar Bearer real — validar no painel/SQL **sem** colar segredo no relatório |

#### 16.2.4 Invocações externas

| Origem | Consumo da chave vazada |
|--------|-------------------------|
| **Cakto / Stripe** | Chamam **URL** das Edge Functions; autenticam com **segredos próprios**, não com SR do Git. |
| **Atacante com SR do Git** | Acesso direto **PostgREST/Auth Admin** como **service_role** no projeto `dbugchiwqwnrnnnsszel` — **crítico** até rotação. |

### 16.3 Matriz de impacto (consolidada)

| Fluxo de negócio | Funções / caminho | Impacto se SR inválida | Severidade |
|------------------|-------------------|------------------------|------------|
| Pagamento Cakto | `cakto-webhook` | Assinaturas/recargas não aplicam | **Crítica** |
| Pagamento Stripe | `stripe-webhook`, checkout | Cobrança/ativação falha | **Crítica** |
| Renovação assinaturas | `check-subscription-renewals` | Expirações incorretas | **Alta** |
| IA BYOK | `ai-proxy`, `ai-byok-credential` | 503/401; app sem IA proxy | **Alta** |
| Provisionamento academia | `platform-provision-gym-admin` | Onboarding B2B bloqueado | **Alta** |
| E-mail interno | `send-email` | Falha se caller usa Bearer SR | **Média** |
| App web login/navegação | Frontend anon | **Normal** se só SR mudar | **Baixa** |

### 16.4 Compatibilidade do mecanismo de substituição

| Alternativa | Compatibilidade com **este** repositório | Observações |
|-------------|------------------------------------------|-------------|
| **Rotação / regeração da chave `service_role` (JWT legado)** no Dashboard → Settings → API | **Compatível** | Todo o código Edge usa `Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')` + `createClient(url, key)` (`@supabase/supabase-js@2` via esm.sh). Documentação interna já prevê `supabase secrets set SUPABASE_SERVICE_ROLE_KEY=…` (**sem executar aqui**). |
| **Atualizar apenas secrets Edge** após nova SR | **Compatível** | Variável **mesmo nome**; consumidores **não** precisam alteração de código se o valor for substituído. |
| **Redeploy Edge Functions** | **Provável necessidade** | Módulos como `cakto-webhook` instanciam cliente no load; após `secrets set`, **planejar** redeploy de **todas** as functions listadas em §16.2.1 ou validar na doc Supabase se cold starts pickam secret novo (**pendência administrativa**). |
| **Rotação do JWT Signing Secret** | **Compatível mas escopo maior** | Invalida **anon**, **service_role** JWT **e** sessões (2236). Exige atualizar **também** `SUPABASE_ANON_KEY` nos secrets Edge e `VITE_SUPABASE_ANON_KEY` no Vercel — **não** é equivalente a “só SR”. |
| **Migração para secret keys modernas (`sb_secret_…`)** | **Não implementada** | Repo **não** lê `SUPABASE_SECRET_KEY`; trocar formato **sem** mudança de código **não** é suportada por evidência local. |
| **RLS / Postgres** | **Sem migration** para rotação de API key | SR bypassa RLS; rotação de chave **não** altera políticas. Senha **postgres** (5.6.9) **não** invalida JWT API keys. |

**Pendências Hosted (humanas, sem acesso nesta fase):**

1. Confirmar no Settings → API se o projeto ainda expõe **service_role JWT** ou também **secret/publishable** novos.  
2. Listar secrets atuais das Edge Functions e comparar **idade** com commit do `.env` (**sem** exportar valores para relatório).  
3. Verificar cron/`pg_net` em produção usa Bearer SR hardcoded em SQL (templates locais sugerem risco).  
4. Confirmar se deploy alternativo (ex. Railway em docs legados) ainda mantém cópia da SR antiga.

### 16.5 Plano de execução futuro (A1.1 – A1.10)

| Etapa | Pré-requisitos | Ação planejada | Impacto op. | Sucesso | Recuperação | Auth. humana |
|-------|----------------|----------------|-------------|---------|-------------|:------------:|
| **A1.1** | Acesso ao relatório R6/R7/A1 | Confirmar compromisso: variável **`SUPABASE_SERVICE_ROLE_KEY`**, tipo **A**, projeto **`dbugchiwqwnrnnnsszel`** | Nenhum | Checklist assinado | — | Sim |
| **A1.2** | A1.1 | Validar inventário §16.2 vs painel **Functions** deployadas | Nenhum | Lista 1:1 funções ativas | — | Sim |
| **A1.3** | A1.2, pendências §16.4 | Escolher: **(1)** só regerar SR JWT **ou** **(2)** JWT Secret + anon + SR (escopo ampliado) | (2) logout global | Decisão documentada | — | Sim |
| **A1.4** | Janela de manutenção acordada | Gerar/copiar **nova** SR **somente** para canal seguro (password manager / secrets painel) — **não** `.env` Git | Nenhum se não vazar | Nova chave no painel | Descartar rascunhos | Sim |
| **A1.5** | A1.4 | Atualizar **`SUPABASE_SERVICE_ROLE_KEY`** em Edge Secrets (+ `SUPABASE_ANON_KEY` se A1.3=2) | Baixo antes de revogar antiga | `secrets list` mostra chaves **presentes** (nomes) | Manter antiga até A1.7 | Sim |
| **A1.6** | A1.5 | **Redeploy controlado** de: `cakto-webhook`, `stripe-webhook`, `check-subscription-renewals`, `send-email`, `ai-proxy`, `ai-byok-credential`, `platform-provision-gym-admin`, `create-checkout-session` | Minutos de risco | Todas funções versão nova / logs sem “Service role not configured” | Repetir deploy; **não** repor SR antiga | Sim |
| **A1.7** | A1.6 | Testes: webhook Cakto/Stripe (sandbox ou evento mínimo), renewals com `RENEWAL_CHECK_TOKEN`, login + `ai-proxy` smoke, checkout Stripe | Pode afetar billing real | Critérios §16.5.F abaixo | Roll **forward** com nova SR; se falha, diagnosticar secrets/redeploy — **proibido** rollback para SR comprometida | Sim |
| **A1.8** | A1.7 verde | **Revogar/desativar** SR antiga no Dashboard (ou aguardar expiração se mecanismo for apenas JWT new `iat`) | Antiga deixa de funcionar | Tentativa com material antigo falha (teste **sem** colar segredo no chat) | Nova SR já em produção | Sim |
| **A1.9** | A1.8 | Amostragem PostgREST/Auth com material antigo **fora** do relatório | — | 401/403 consistentes | — | Sim |
| **A1.10** | A1.9 | Registrar data/hora, operador, funções redeployadas, testes; iniciar R7 **D/E** (Git) e **B** (Gemini) separado | — | Evidência em auditoria | — | Sim |

**Testes A1.7 (mínimo):**

- Edge log: ausência de erros `Invalid API key` / `Service role not configured`.  
- `cakto-webhook` / `stripe-webhook`: HTTP 2xx em payload de teste configurado.  
- Usuário autenticado: `functions.invoke('ai-proxy', …)` não 503 por SR.  
- **Não** incluir valores de Authorization em tickets.

### 16.6 Plano de recuperação

| Cenário | Detecção | Resposta | Proibido |
|---------|----------|----------|----------|
| Webhooks falham 401/500 após troca | Logs Edge + fila Cakto/Stripe | Verificar secret `SUPABASE_SERVICE_ROLE_KEY` + redeploy; corrigir typo | Reativar SR **comprometida** |
| BYOK/IA fora | App 503, códigos `AI_AUTHORIZATION_UNAVAILABLE` | Confirmar SR + `AI_CREDENTIALS_ENCRYPTION_KEY` (independente da SR) | Colar SR em `.env` commitado |
| Cron renewals parado | Job HTTP falha / assinaturas não renovam | Atualizar Bearer no cron **se** ainda apontava SR antiga; validar `RENEWAL_CHECK_TOKEN` | Publicar nova SR no SQL versionado |
| Janela parcial (nova SR em secrets, antiga ainda válida) | Duas chaves ativas | **Aceitável** brevemente entre A1.5 e A1.8; encurtar janela | Deixar antiga válida após A1.8 |
| Falha total pós-A1.8 | Produção down admin paths | **Forward fix**: gerar **outra** SR nova, repetir A1.5–A1.7 | Restaurar backup Git do `.env` |

**Preservação durante substituição:** manter tráfego usuário (anon) enquanto corrige Edges; comunicar se A1.3 incluir JWT Secret (logout).

### 16.7 Riscos residuais

- SR **ainda válida** até A1.8 executado.  
- Histórico Git remoto (R7 **E**) **independente** da rotação.  
- `.env` local dev com SR — vetor de reexposição se copiado.  
- `send-email` aceita Bearer = SR: evitar callers que enviem SR em headers logáveis.  
- Projeto único: erro em A1 afeta **produção** imediata.  
- Anon/JWT em `.env.local.backup` e transcrições — **fora** do escopo de rotação só-SR.

### 16.8 Pendências administrativas

| ID | Pendência | Bloqueia execução? |
|----|-----------|-------------------|
| P-A1-01 | Confirmar funções **efetivamente deployadas** no projeto Hosted | Parcial (inventário pode divergir) |
| P-A1-02 | Formato de chave ativa (JWT legado vs secret moderna) | Só se migrar para `sb_secret_` |
| P-A1-03 | Cron/`pg_net` com Bearer SR real | Pode quebrar renewals pós-rotação |
| P-A1-04 | Deploy legado Railway/outro host com SR | Pode manter SR antiga viva |
| P-A1-05 | Visibilidade repo GitHub + necessidade filter-repo (R7 E) | Não bloqueia rotação |

### 16.9 Autorizações futuras necessárias

1. **Owner** projeto Supabase + GitHub — janela de manutenção produção.  
2. Aprovação explícita para **A1.3** escopo (só SR vs JWT Secret global).  
3. Aprovação **redeploy** Edge Functions e smoke em **billing** real ou sandbox.  
4. Operador com acesso **Cakto/Stripe** para correlacionar webhooks pós-troca.  
5. **Não** iniciar R7 **B/D/E/F** nem saneamento transcrição neste pacote A1 sem ordem separada.

### 16.10 Veredito A1

### **PREPARAÇÃO CONCLUÍDA — PRONTA PARA REVISÃO HUMANA**

Mecanismo de substituição **identificado** (regeração **`service_role` JWT** + atualização **`SUPABASE_SERVICE_ROLE_KEY`** nos secrets Edge + redeploy + revogação da chave antiga). Pendências **P-A1-01…05** exigem conferência no painel, **sem** impedir o desenho do plano.

*(Não se aplica `PREPARAÇÃO BLOQUEADA`.)*

### 16.11 Encerramento A1

- **Alterado** somente este relatório (`§16`).  
- **Nenhuma** credencial exibida nesta seção; **nenhuma** operação Hosted; **nenhuma** alteração de secrets, rotação, deploy, migration ou código.  
- **Nenhuma** escrita Git; `.env` e arquivos sensíveis **inalterados**.  
- **Não** iniciados A2, B, D, E, F nem saneamento de transcrições.

**Aguardar revisão humana antes de executar A1.4–A1.10.**

---

## 17. Revisão do mecanismo de contenção Supabase — A1.1

**Data:** 2026-12-15  
**Projeto:** `dbugchiwqwnrnnnsszel` (dev + produção).  
**Fontes:** documentação Supabase (migração API keys, rotação de vazamento, JWT signing keys, API keys, secrets Edge); código local READ-ONLY.  
**Modo:** sem Hosted, rotação, código, deploy ou Git de escrita.

### 17.0 Relação com a §16 (o que foi superado)

| §16 (A1) | Status após A1.1 |
|----------|------------------|
| Mecanismo principal: **regerar `service_role` JWT** + `SUPABASE_SERVICE_ROLE_KEY` + redeploy | **Superado** — a documentação atual prioriza **secret key (`sb_secret_`)** + desativação controlada das chaves legadas; não descreve rotação isolada e permanente só da JWT `service_role` sem migração ou desativação legacy. |
| A1.3 opção “só SR” vs JWT Secret global | **Refinado** — separar **(B)** migração API keys (publishable/secret) de **(C)** JWT Signing Keys (migração Auth independente). |
| Coexistência legado + novo | **Mantido** — ambos os sistemas funcionam em paralelo até desativar legacy no Dashboard. |
| Inventário §16.2, matriz de impacto §16.3, recuperação §16.6 | **Mantidos** (ainda válidos). |
| `pg_net` Bearer SR | **Reforçado** — com secret keys, usar header **`apikey`**, não `Authorization: Bearer` (doc migração). |

### 17.1 Síntese das três estratégias (documentação oficial)

#### Estratégia A — Manter chave legada (só trocar valor da `service_role` JWT)

| Aspecto | Achado |
|---------|--------|
| Suporte atual | Chaves **`anon`** / **`service_role`** continuam válidas até **desativação explícita** das legacy keys (`Settings > API Keys`). Criar publishable/secret **não** revoga as antigas. |
| Rotação pontual da JWT `service_role` | O guia [**Rotate a leaked API key**](https://supabase.com/docs/guides/security/rotate-leaked-api-keys) para vazamento de **`service_role`** prescreve: **(1)** criar **nova secret key**; **(2)** substituir em todos os consumidores; **(3)** desativar legacy keys — **não** “regenerar só a linha service_role” como procedimento principal. |
| Desativar legacy | `enabled=false` nas legacy keys afeta **`anon` e `service_role` juntas** — exige publishable no frontend antes da desativação. |
| Contenção da cópia vazada no Git | **Insuficiente a longo prazo** se a JWT antiga continuar válida: qualquer um com o blob Git mantém acesso `service_role` até **desativação legacy** e/ou revogação do **legacy JWT secret** (signing keys). |
| Compatibilidade FitCoach | **Zero alteração de código** só troca o valor injetado em `SUPABASE_SERVICE_ROLE_KEY` **se** o painel ainda emitir uma JWT `service_role` nova com o **mesmo** JWT secret — isso **não** está documentado como fluxo suportado de rotação; o caminho documentado é **secret key**. |

**Conclusão A:** útil apenas como **ponte de emergência mínima** (atualizar secret Edge com nova materialidade **ainda legada**) se secret keys ainda não existirem no projeto — **não** é a estratégia mais segura nem alinhada à depreciação (early 2027). **Não presumir** regeneração individual da JWT sem impacto no `anon`.

#### Estratégia B — Migrar para secret key moderna (`sb_secret_`)

| Aspecto | Achado |
|---------|--------|
| Privilégio | Secret key mapeia ao mesmo papel Postgres **`service_role`** / `BYPASSRLS` ([API keys](https://supabase.com/docs/guides/getting-started/api-keys)). |
| `supabase-js@2` no repo | **Compatível** — `createClient(SUPABASE_URL, sb_secret_...)` documentado; Edges usam `esm.sh/@supabase/supabase-js@2`. |
| Variáveis Edge injetadas | Hosted expõe **`SUPABASE_SECRET_KEYS`** (JSON por nome, ex. `default`) e **`SUPABASE_PUBLISHABLE_KEYS`**; legacy **`SUPABASE_SERVICE_ROLE_KEY`** / **`SUPABASE_ANON_KEY`** coexistem ([Functions secrets](https://supabase.com/docs/guides/functions/secrets)). |
| Nome no código local | Repo lê só **`SUPABASE_SERVICE_ROLE_KEY`**; adaptação central recomendada em **`_shared/auth.ts`** (+ webhooks que instanciam cliente direto). |
| Coexistência | Nova secret + legacy SR **em paralelo** até desativar legacy — permite cutover por consumidor. |
| Contenção do vazamento | Criar secret key **nova** (ex. `rotated_secret_key`), migrar consumidores, depois **desativar** legacy / excluir chave comprometida ([Rotate leaked](https://supabase.com/docs/guides/security/rotate-leaked-api-keys)). |
| Frontend | Ao desativar legacy, **`VITE_SUPABASE_ANON_KEY`** → **publishable** (`sb_publishable_`) no Vercel/.env.local (não no `.env` Git). |
| `pg_net` / cron | Trocar `Authorization: Bearer <JWT SR>` por header **`apikey`** com secret key ([Migrating](https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys)). |
| `verify_jwt` (plataforma) | Com secret/publishable, doc exige **`verify_jwt = false`** em funções que autenticam por API key ou validação própria; `verify_jwt` legado valida JWT, não autentica caller com só API key. **Repo sem `config.toml`** — estado por função no Dashboard é **pendência** (§17.8). |
| Deploy | Doc: secrets customizados recarregam **sem** redeploy; **mudança de código** (ler `SUPABASE_SECRET_KEYS`) **exige** deploy das functions alteradas. |

**Conclusão B:** **mecanismo recomendado** para FitCoach contendo SR vazada, alinhado à doc de rotação de vazamento e migração.

#### Estratégia C — Migrar também JWT Signing Keys

| Aspecto | Achado |
|---------|--------|
| Independência | Doc [**Migrating to new API keys**](https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys): signing keys é **migração separada**; secret/publishable **não** substituem o JWT secret do Auth automaticamente. |
| Quando necessário para SR vazada | Ao **desativar legacy keys** após vazamento de `service_role`, o guia de rotação remete a **revogar o legacy JWT secret** via signing keys para impedir que JWTs antigos (incl. SR vazada) continuem confiáveis. |
| Impacto usuários | Rotação signing keys: **novos** access tokens com chave nova; tokens não expirados **ainda aceitos** — **sem** logout forçado imediato ([Signing keys](https://supabase.com/docs/guides/auth/signing-keys)). |
| FitCoach `_shared/auth.ts` | `auth.getUser(token)` via cliente anon + header — **não** verifica JWT manualmente com legacy secret no código; risco principal é **`verify_jwt=true`** no gateway da Edge (pendente Hosted). **`getClaims()`** / JWKS recomendados se houver verificação custom ou verify_jwt desligado. |
| Anon / SR JWT legadas | Desativação legacy keys ≠ signing keys; revogar legacy JWT secret é passo **adicional** após migrar API keys. |
| Escopo produção única | Migração signing keys no Dashboard é **sem downtime** documentado, mas exige checklist verify_jwt e caches JWKS (~20 min em cenários custom). |

**Conclusão C:** **não obrigatória** para **primeiro** cutover da SR → secret key, mas **necessária no plano de contenção completa** antes de desativar legacy JWT keys após vazamento de `service_role` (conforme doc de rotação). Tratar como **fase C1** após **B** estabilizado, com janela distinta da troca de secret key.

### 17.2 Revisão dos oito consumidores Edge (privilegiados)

Legenda adaptação **B:** `SR` = ler `JSON.parse(SUPABASE_SECRET_KEYS)['default']` (ou chave nomeada `rotated_secret_key`); fallback opcional a `SUPABASE_SERVICE_ROLE_KEY` só na janela de migração. **Pub** = `SUPABASE_PUBLISHABLE_KEYS['default']` ou legacy `SUPABASE_ANON_KEY`. **Auth usuário** = `requireAuthenticatedUser` (inalterado em privilégio; pode mudar fonte da chave publicável).

| # | Arquivo | Variáveis atuais | Auth entrada | Uso admin (SR) | Adaptação B | Redeploy código | Regressão |
|---|---------|------------------|--------------|----------------|-------------|-----------------|-----------|
| 1 | `ai-proxy/index.ts` | SR via `createServiceClient`; anon via `requireAuthenticatedUser` | JWT usuário | RPC rate, BYOK, bypass RLS | `createServiceClient` → SR; auth → Pub | Sim (via `_shared`) | Login + invoke texto; rate limit; consent aluno |
| 2 | `ai-byok-credential/index.ts` | Idem | JWT usuário | Criptografia BYOK, writes privilegiados | Idem | Sim | upsert/revoke/status |
| 3 | `platform-provision-gym-admin/index.ts` | Idem | JWT Super Admin RPC | `auth.admin.createUser` | Idem | Sim | Fluxo provisionamento (staging) |
| 4 | `cakto-webhook/index.ts` | `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` módulo | `x-webhook-secret` (Cakto) | Billing RPC/trusted | Trocar leitura para **SR** secret key no `createClient` | Sim | Webhook pago sandbox; idempotência |
| 5 | `stripe-webhook/index.ts` | SR por request | Assinatura Stripe | Billing + idempotência | SR secret key | Sim | Evento teste Stripe |
| 6 | `check-subscription-renewals/index.ts` | SR + `RENEWAL_CHECK_TOKEN` | Bearer **renewal token** (não SR) | Atualiza assinaturas | SR secret key; **cron SQL** `apikey` se aplicável | Sim | POST cron autorizado |
| 7 | `send-email/index.ts` | `SUPABASE_SERVICE_ROLE_KEY`, `SEND_EMAIL_INTERNAL_SECRET` | Bearer **igual SR** ou header interno | Envio e-mail | **Crítico:** secret key **não** deve ser Bearer padrão Supabase; preferir só `SEND_EMAIL_INTERNAL_SECRET` ou validação explícita `apikey`/secret name | Sim | 401 sem credencial; não logar headers |
| 8 | `create-checkout-session/index.ts` | SR + Stripe; auth usuário | JWT usuário | Leitura planos (RLS bypass) | SR + Pub via `_shared` | Sim | Checkout |

**`get-checkout-session`:** só anon auth + Stripe — **fora** dos 8 SR; exige **Pub** no frontend quando legacy anon for desativada, não SR.

**`_shared/auth.ts` (separação obrigatória):**

| Função | Papel | Adaptação B |
|--------|-------|-------------|
| `requireAuthenticatedUser` | Cliente **publicável** + JWT sessão | Trocar `SUPABASE_ANON_KEY` por `SUPABASE_PUBLISHABLE_KEYS['default']` (dual-read na migração). **Não** usar secret key aqui. |
| `createServiceClient` | Cliente **secret** / admin | Trocar para `SUPABASE_SECRET_KEYS['default']` (dual-read opcional). |

### 17.3 Matriz de decisão

| Critério | A — Legado JWT SR | B — Secret + Publishable | C — + JWT Signing Keys |
|----------|-------------------|---------------------------|-------------------------|
| **Contenção chave exposta** | Baixa se legacy permanece ativa | **Alta** (nova secret + desativação legacy) | **Máxima** após revogar legacy JWT secret |
| **Compatibilidade código** | Alta (só valor) | Média (helper + 8 deploys + Vercel) | Média/Alta (verify_jwt, poss. `getClaims`) |
| **Impacto usuários** | Baixo se só SR trocada *e* legacy JWT secret igual | Baixo até desativar legacy; **médio** na desativação (exige publishable no app) | Baixo na rotação signing (sem logout forçado doc) |
| **Impacto Edge** | Mínimo sem mudar código | Médio (auth + send-email + cron) | Adicional se `verify_jwt` ativo |
| **Deploy** | Opcional se só secret Hosted legado | **Obrigatório** (código) + secrets | Dashboard Auth + poss. config functions |
| **Complexidade** | Baixa aparente; **risco oculto** | **Média** | **Alta** (duas migrações) |
| **Risco indisponibilidade** | Baixo curto prazo; **alto** se desativar legacy sem publishable | Médio (billing/webhooks na janela) | Baixo/médio (JWKS cache) |
| **Reversibilidade** | Reativar legacy keys no Dashboard | Legacy reativável até desativar | Chaves signing reversíveis (doc) |

### 17.4 Recomendação fundamentada

**Adotar Estratégia B como contenção principal da `SUPABASE_SERVICE_ROLE_KEY` vazada**, seguindo o procedimento oficial de vazamento:

1. Criar **nova secret key** nomeada (ex. `rotated_secret_key` ou usar `default` novo).  
2. Adaptar **`_shared/auth.ts`** + quatro funções que leem SR diretamente; dual-read durante migração.  
3. Atualizar **Vercel** / `.env.local` com **publishable** antes de desativar legacy.  
4. Corrigir **`pg_net`/cron** para header `apikey` (P-A1-03).  
5. Smoke §17.5 passo 7.  
6. **Desativar legacy keys** no Dashboard — etapa que **invalida** a JWT do Git.  
7. **Fase C (signing keys + revogar legacy JWT secret)** conforme doc de rotação — **após** B estável, **não** no mesmo dia que cutover billing se evitável.

**Estratégia A** restrita a: projeto **sem** secret keys criadas ainda e necessidade de contenção **em horas** — criar secrets no Dashboard primeiro; **evitar** apenas regravar `SUPABASE_SERVICE_ROLE_KEY` legada sem plano de desativação.

**Não** migrar todos os clientes para `createServiceClient` — manter **dois clientes** (user vs admin) como hoje.

### 17.5 Plano de execução revisado (Estratégia B — não executar)

| # | Etapa | Pré-requisitos | Ação | Sucesso | Recuperação |
|---|-------|----------------|------|---------|-------------|
| 1 | Dependências | Aprovação humana | Confirmar lista §17.2 + P-A1-01…05 + Vercel + cron SQL + Railway | Inventário assinado | — |
| 2 | Adaptação local | Branch autorizado | Helper `resolveSecretKey` / `resolvePublishableKey` em `_shared/auth.ts`; ajustar 4 webhooks/cron callers | Review + tipos | Reverter commit |
| 3 | Revisão/testes | PR | Testes manuais planejados; **sem** usar credencial vazada | Checklist QA | — |
| 4 | Secret key Hosted | Owner Dashboard | Criar secret key; confirmar `SUPABASE_SECRET_KEYS` nas Edge secrets | Chave nomeada existe | Excluir chave nova se erro |
| 5 | Consumidores | Etapa 4 | Deploy functions; atualizar Vercel publishable; **não** desativar legacy | Edges usam nova secret | Dual-read legacy |
| 6 | Deploy controlado | 5 | Deploy das 8 functions + `_shared` | Sem 500 `Service role not configured` | Redeploy anterior |
| 7 | Smoke críticos | 6 | Cakto, Stripe, renewals, ai-proxy, BYOK, checkout, provisionamento | §16 matriz verde | Forward fix nova secret |
| 8 | Sem dependência SR antiga | 7 | Auditoria callers (CI, scripts, `.env` dev) | Nenhum uso legado intencional | — |
| 9 | Desativar comprometida | 8 | Desativar **legacy keys** ou deletar secret comprometida | Legacy `enabled: false` | Reativar legacy **só** se emergência — **reexpõe** vazamento |
| 10 | Contenção | 9 | Opcional **C1**: migrar/revogar legacy JWT secret (signing keys) | SR Git retorna 401 | Seguir doc signing keys standby |

**Se Estratégia C for mandatada cedo:** executar após passo 7, com checklist Dashboard: `verify_jwt` por função, migrar JWT secret → signing keys, aguardar TTL access token + margem antes de revogar legacy secret; **não** confundir com troca de `SUPABASE_SECRET_KEYS`.

### 17.6 Plano C — impactos adicionais (referência)

| Área | Impacto |
|------|---------|
| Sessões (2236 transcrição) | Revogar legacy JWT secret **invalida** confiança em tokens antigos mais cedo que só desativar SR; signing keys rotation **doc:** sem logout imediato |
| Edges com JWT usuário | Garantir `verify_jwt` compatível ou `false` + `requireAuthenticatedUser` / `@supabase/server` |
| `SUPABASE_JWKS` injetado | Disponível no runtime Edge ([secrets](https://supabase.com/docs/guides/functions/secrets)) — base para verificação futura |
| Anon/service_role JWT | Desativação legacy já cobre API keys; signing keys cobre **tokens Auth** e confiança no JWT secret antigo |

### 17.7 Riscos residuais (pós-revisão)

- Secret key em Git histórico **substituída** por nova secret, mas **Git ainda contém** material até filter-repo (R7 E).  
- `send-email` compara Bearer à SR — risco de design com secret keys.  
- Desativar legacy **sem** publishable no Vercel derruba o app cliente.  
- Produção única: erro na ordem 5→9 afeta billing real.

### 17.8 Pendências administrativas (não comprováveis localmente)

| ID | Pendência |
|----|-----------|
| P-A1.1-01 | Projeto já possui publishable/secret keys criadas ou só legacy |
| P-A1.1-02 | Valores presentes em `SUPABASE_SECRET_KEYS` / `SUPABASE_PUBLISHABLE_KEYS` no Hosted |
| P-A1.1-03 | Estado migração JWT Signing Keys (legacy secret ainda ativo?) |
| P-A1.1-04 | Functions deployadas vs lista repo |
| P-A1.1-05 | `verify_jwt` por function no Dashboard |
| P-A1.1-06 | Cron `check-subscription-renewals` real (pg_net headers) |
| P-A1.1-07 | Secrets Edge além dos defaults (Cakto, Stripe, renewal, BYOK encryption) |
| P-A1.1-08 | Consumidores externos (Railway, scripts CI) com SR antiga |

### 17.9 Autorizações futuras

1. Aprovar **Estratégia B** (e cronograma **C** opcional).  
2. Aprovar PR de código `_shared` + 8 functions (**não** nesta fase).  
3. Janela produção + rollback **forward-only**.  
4. Owner Dashboard + Vercel env.

### 17.10 Veredito A1.1

### **ESTRATÉGIA DEFINIDA — PRONTA PARA APROVAÇÃO HUMANA**

**Estratégia escolhida:** **B** (secret/publishable + desativação legacy), com **C** planificada para revogação completa do legacy JWT secret após estabilização, conforme documentação de rotação de `service_role` vazada.

§16 permanece referência histórica; **procedimento operacional preferencial** = §17.4–17.5.

### 17.11 Encerramento A1.1

- **Alterado** somente este relatório (`§17`).  
- **Nenhuma** credencial exibida; **nenhuma** operação Hosted, rotação, revogação, deploy, migration ou alteração de código.  
- **Nenhuma** escrita Git; arquivos sensíveis inalterados.  
- **Não** iniciados A1.4–A1.10 nem execução automática.

**Aguardar revisão humana e aprovação explícita da Estratégia B antes de qualquer PR ou Dashboard.**