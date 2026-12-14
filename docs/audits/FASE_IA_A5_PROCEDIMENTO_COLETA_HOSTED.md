# FITCOACH.IA — FASE IA-A.5
## Procedimento operacional de coleta manual READ-ONLY Hosted

**Projeto:** `dbugchiwqwnrnnnsszel`  
**Escopo:** inventário e auditoria estrutural do BYOK Gemini individual.  
**Ambiente:** Supabase Hosted — SQL Editor.  
**Autorização:** exclusivamente consultas READ-ONLY.

**Pacote SQL:** `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql`  
**Registro e ordem alternativa:** `docs/audits/FASE_IA_A5_1_2_REGISTRO_E_EXECUCAO.md`

---

## 1. Preparação

Antes de começar:

1. Acesse o dashboard do Supabase.
2. Confira se o projeto selecionado tem exatamente a referência `dbugchiwqwnrnnnsszel`.
3. Abra o SQL Editor.
4. Abra localmente os arquivos:
   - `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql`
   - `docs/audits/FASE_IA_A5_1_2_REGISTRO_E_EXECUCAO.md`
5. Crie uma pasta local para armazenar os resultados da coleta.
6. Preencha data, horário e operador no modelo de registro.

**Não utilize Run all.** Execute somente os blocos individuais indicados no guia (cada bloco começa com `-- ========== R…` no arquivo SQL).

## 2. Regras obrigatórias durante a coleta

Permitido:

- SELECT em catálogos PostgreSQL.
- SELECT em `information_schema`.
- Consultas `to_regclass`.
- `pg_get_functiondef` para inspeção local.
- Exportação dos resultados para armazenamento local.

Proibido:

- INSERT, UPDATE, DELETE, TRUNCATE.
- CREATE, ALTER, DROP ou qualquer DDL.
- DO, CALL ou execução de funções de negócio.
- SELECT que invoque RPCs de negócio.
- Aplicação de migrations.
- Alteração de policies, grants, funções ou triggers.
- Compartilhamento bruto do resultado R13-B.

Se uma consulta apresentar erro, registre o bloco e a mensagem resumida. Não tente corrigir objetos no Hosted.

## 3. Sequência de execução

### Etapa A — Identificação do PostgreSQL

Execute primeiro:

- R16-A0.

Registre:

- Colunas de `pg_auth_members`.
- Presença de `inherit_option`.
- Presença de `set_option`.
- Versão do servidor.

Escolha somente um ramo:

- PostgreSQL 16+: R16-A1, R16-A1b, R16-A2 e R16-A3.
- PostgreSQL anterior ao 16: R16-A1-legacy, R16-A1-legacy-b e R16-A2-legacy.

**Não execute o ramo escolhido nesta etapa** — apenas documente a decisão. O ramo R16 será executado na Etapa G.

Não execute consultas de ambos os ramos.

### Etapa B — Inventário inicial

Execute:

- R0-A
- R0-B
- R0-C
- R15

Registre a existência nominal dos objetos. Não classifique um objeto como estruturalmente compatível apenas porque seu nome existe.

### Etapa C — Estrutura das tabelas

Execute:

- R01
- R02
- R03
- R04

Se R01 não encontrar nenhuma das tabelas esperadas, registre essa situação e não interprete a ausência de resultados dos blocos seguintes como prova de compatibilidade.

### Etapa D — Segurança das tabelas

Execute:

- R05-A
- R05-B
- R06
- R07

Registre:

- RLS habilitado e forçado.
- Quantidade e conteúdo das policies.
- Grants de tabelas.
- Grants de colunas.

Não conclua que o acesso está seguro apenas porque RLS está habilitado. A análise depende das policies e dos privilégios.

### Etapa E — Segurança das funções

Execute:

- R08
- R09-A
- R09-B
- R10
- R11

Registre:

- Assinaturas e overloads.
- Proprietários.
- `SECURITY DEFINER`.
- Volatilidade.
- `search_path`.
- ACLs.
- Triggers.

Não execute nenhuma função inventariada.

### Etapa F — Dependências e definições

Execute:

- R12-A
- R12-B
- R13-A
- R13-B

**Atenção ao R13-B:** armazene a saída integral somente em arquivo local privado. Não cole o conteúdo bruto em conversas, tickets ou repositórios.

O R12 representa dependências estáticas e não comprova ausência de SQL dinâmico.

### Etapa G — Legado e propriedade

Execute:

- R14
- R16-B
- R16-C
- O ramo R16 selecionado na Etapa A.

Não interprete a existência de RPCs legadas como autorização para removê-las.

## 4. Registro dos resultados

Para cada bloco, registre:

- Nome do bloco.
- Status: OK, vazio ou erro.
- Quantidade de linhas.
- Arquivo local de evidência.
- Observações.
- Mensagem resumida de erro, se houver.

No R0-B, use:

- `PRESENTE_NOMINALMENTE`
- `AUSENTE`
- `PRESENTE_MAS_NAO_VALIDADA`

A terceira classificação somente poderá ser utilizada depois da análise estrutural correspondente.

## 5. Proteção das evidências

Não compartilhar:

- Definições integrais R13-B.
- API keys.
- JWTs.
- Tokens `service_role`.
- Connection strings.
- Dados pessoais ou identificadores desnecessários.

Para análise posterior, compartilhar preferencialmente:

- Contagens.
- Booleans.
- Nomes de objetos.
- Assinaturas de funções.
- Matriz R0-B.
- Grants resumidos por role.
- Resumo das policies.
- Resultado de R16.
- Divergências identificadas.

## 6. Critério de encerramento da coleta

A coleta estará concluída quando:

- Todos os blocos aplicáveis tiverem sido executados ou registrados como erro/pulados justificadamente.
- O ramo R16 correto estiver documentado.
- As evidências estiverem armazenadas localmente.
- R13-B estiver protegido.
- O modelo de registro estiver preenchido.

A conclusão da coleta não significa aprovação de segurança ou autorização de implementação.

**Após a coleta, interromper e aguardar análise técnica (IA-A.5.2 ou fase equivalente). Não aplicar correções, migrations ou alterações no Hosted.**

---

## Alinhamento com o pacote SQL (IA-A.5.1.2)

| Bloco no procedimento | Marcador no `FASE_IA_A5_HOSTED_READONLY.sql` |
|----------------------|---------------------------------------------|
| R16-A0 … R16-A2-legacy | Comentários `-- ========== R16-…` |
| Todos os blocos R0–R15 | Presentes no mesmo arquivo |

**Nota:** `FASE_IA_A5_1_2_REGISTRO_E_EXECUCAO.md` sugere executar R16-B após R06/R07; este procedimento agrupa R16-B/C na Etapa G. Ambas as ordens são válidas para READ-ONLY.