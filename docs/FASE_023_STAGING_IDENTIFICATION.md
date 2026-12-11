# FASE 023 — Identificação do ambiente Supabase Staging

**Fase:** 023-C.1.1 (atualizado C1.3 — bloqueio produção)  
**Status do registro:** formulário formal — **não autoriza conexão, SQL, migrations, deploy ou commit.**  
**Última atualização:** 2025-11-24

---

## Classificação (023-C.1.1)

| Classificação | Aplicável |
|---------------|-----------|
| STAGING IDENTIFICADO E DOCUMENTADO | ☐ |
| **STAGING NÃO IDENTIFICADO** | ☑ |
| **PRODUÇÃO IDENTIFICADA — USO COMO STAGING REPROVADO** | ☑ (C1.3) |

**Motivo (staging):** não existe Project Ref de staging distinto registrado na Seção 1.

**Motivo (bloqueio):** o projeto `dbugchiwqwnrnnnsszel` foi confirmado como **única produção** — **NÃO ELEGÍVEL PARA STAGING** (ver Seção 1b e `FASE_023_C1_3_BLOQUEIO_PRODUCAO.md`).

---

## 1. Registro oficial do projeto staging (preenchimento humano)

> Preencher somente após confirmação explícita. **Não** usar inferência a partir de docs legados ou arquivos `.env`.

| Campo | Valor registrado |
|-------|------------------|
| Nome do projeto staging | _Pendente_ |
| Organização Supabase responsável | _Pendente_ |
| Project Ref oficial | _Pendente_ |
| URL do projeto | _Pendente_ (formato esperado: `https://<project-ref>.supabase.co` — sem credenciais) |
| Responsável pela confirmação | _Pendente_ (nome + papel) |
| Data da confirmação | _Pendente_ (AAAA-MM-DD) |
| Evidência da identificação | _Pendente_ (ex.: link interno para ticket, ata de reunião, captura do Dashboard com ref visível — **sem** anon/service_role keys) |
| Confirmação de independência da produção | _Pendente_ — staging **deve** ser projeto com ref **≠** `dbugchiwqwnrnnnsszel` |

### Instruções para evidência

- A evidência deve mostrar o **Project Ref** e o **nome do projeto** no painel Supabase ou em documento interno aprovado.
- **Proibido** anexar ou colar neste arquivo: `service_role`, `anon` key, JWT, senhas, conteúdo de `.env` / `.env.local`.

---

## 1b. Registro de produção (confirmado — NÃO usar como staging Fase 023)

| Campo | Valor registrado |
|-------|------------------|
| Project Ref | `dbugchiwqwnrnnnsszel` |
| URL do projeto | `https://dbugchiwqwnrnnnsszel.supabase.co` |
| Finalidade confirmada | **PRODUÇÃO DO FITCOACH.IA** |
| Responsável pela confirmação | Responsável pelo projeto |
| Data da confirmação | 2025-11-24 |
| Elegível como staging Fase 023 | **NÃO** — **NÃO ELEGÍVEL PARA STAGING** |
| Observação | Não existe outro projeto Supabase de produção com Reference ID diferente (declaração C1.3) |

**Bloqueio:** aplicar 020a, 020b ou 021 neste ref sem staging prévio e GO humano é **proibido** pela governança 023.

---

## 2. Refs legados encontrados na documentação do repositório

Estes identificadores aparecem em guias/scripts **sem** rótulo formal “staging” ou “produção” neste repositório.  
**Não atribuir finalidade** (produção, staging, desenvolvimento, abandonado) **sem confirmação humana.**

| Project Ref | Onde foi citado (amostra) | Finalidade atribuída no repo |
|-------------|---------------------------|------------------------------|
| `dbugchiwqwnrnnnsszel` | Vários arquivos em `docs/` (webhooks Cakto, etc.) | **PRODUÇÃO** (confirmado C1.3) — **não** staging |
| `naywfhxyjlfzqhmcklzd` | `docs/DEPLOY_WEBHOOK_MANUAL.md` (ex.: `supabase link --project-ref …`) | **Não declarada** |

### Registro de esclarecimento humano (preencher por responsável)

| Project Ref | Finalidade confirmada (humano) | Confirmado por | Data | Evidência |
|-------------|-------------------------------|----------------|------|-----------|
| `dbugchiwqwnrnnnsszel` | **PRODUÇÃO** (não staging) | Responsável pelo projeto | 2025-11-24 | Fase 023-C.1.3 |
| `naywfhxyjlfzqhmcklzd` | _Pendente_ | _Pendente_ | _Pendente_ | _Pendente_ |

---

## 3. Relação com o gate de aprovação (Fase 023-B.3.3)

| Gate | Campo equivalente | Estado |
|------|-------------------|--------|
| **A** — Projeto staging exclusivo identificado e autorizado | Seção 1 deste documento | ✗ **Reprovado** — produção `dbugchiwqwnrnnnsszel` não é staging (C1.3); aguardar ref **diferente** |

Atualização deste arquivo com a Seção 1 completa **é pré-requisito** para marcar o gate A; ainda **não** autoriza execução de migrations.

---

## 4. Seção de aprovação (pendente)

| Aprovação | Responsável | Data | Assinatura / referência (ticket) | Status |
|-----------|-------------|------|----------------------------------|--------|
| Staging identificado (Seção 1) | _Pendente_ | _Pendente_ | _Pendente_ | ☐ Pendente |
| Staging ≠ produção | _Pendente_ | _Pendente_ | _Pendente_ | ☐ Pendente |
| Refs legados esclarecidos (Seção 2) | _Pendente_ | _Pendente_ | _Pendente_ | ☐ Pendente |
| Autorização para **solicitar** GO de execução em staging (não é GO de apply SQL) | Direção técnica / Produto | _Pendente_ | _Pendente_ | ☐ Pendente |

**Nota:** “Aprovação para solicitar GO” ≠ permissão para `db push`, SQL de escrita ou deploy. GO de execução permanece documento separado.

---

## 5. Confirmações da Fase 023-C.1.1

| Restrição | Cumprida |
|-----------|----------|
| Sem conexão Supabase | Sim |
| Sem SQL / migrations / db push | Sim |
| Sem leitura ou impressão de `.env` | Sim |
| Sem alteração de configuração de conexão | Sim |
| Sem commit / push / deploy | Sim |
| Sem inferência nos campos oficiais de staging | Sim |

---

## 6. Próximo passo permitido (após preenchimento humano)

1. Responsável DevOps/Produto preenche **Seção 1** e **Seção 2** (tabela de esclarecimento).  
2. Anexa evidência conforme critérios acima.  
3. Obtém aprovações **Seção 4**.  
4. Atualiza classificação para **STAGING IDENTIFICADO E DOCUMENTADO** somente quando todos os campos da Seção 1 estiverem preenchidos e a independência da produção estiver marcada.

**Até lá:** classificação permanece **STAGING NÃO IDENTIFICADO**.

---

*Documento criado na Fase 023-C.1.1. Nenhuma implantação autorizada.*