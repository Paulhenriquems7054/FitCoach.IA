# FASE A43.3 — Decisão GO / NO-GO

**Data:** 2025-12-10 (UTC-3)  
**Projeto Supabase:** `dbugchiwqwnrnnnsszel`  
**Documento base:** `FASE_A43_3_VALIDACAO_PRE_IMPLEMENTACAO.md`

---

## Classificação

## **B — GO CONDICIONAL**

Há pendências **específicas e mensuráveis** que devem ser resolvidas (ou explicitamente aceitas pelo responsável) **antes** de autorizar qualquer apply SQL no Supabase Hosted ou janela de mudança em produção.

A preparação **local** de migrations e ajustes de código (sem apply Hosted) pode iniciar **somente** seguindo as condições abaixo.

---

## Condições para avançar

| # | Condição | Responsável | Bloqueia Hosted apply? |
|---|----------|-------------|------------------------|
| C1 | Executar e colar blocos **A43.3-GRANT-\*** / **A43.3-COL-\*** / **A43.3-F-EXIST** | Operador SQL | **Sim** (matriz grants) |
| C2 | Confirmar visualmente Reference ID `dbugchiwqwnrnnnsszel` no Dashboard | Operador | **Sim** |
| C3 | Validar existência de `link_staff_company_membership(uuid,text,text)` ou plano de fallback convites | Operador + dev | **Sim** para fluxo staff |
| C4 | Consultar logs/métricas RPC P0 (7d) ou declarar por escrito “sem consumidores externos conhecidos” | Operador | **Sim** para Onda 1 REVOKE |
| C5 | Patch assert: **não** permitir `subscription_status = 'trial'` no Hosted | Dev (migration local) | **Sim** se omitido |
| C6 | Ajustar SQL Onda 1: `REVOKE EXECUTE` (não `REVOKE ALL`); assinaturas de VAL-01 | Dev | **Sim** se ignorado |
| C7 | Fundir `protect_users_billing_columns` INSERT (018) + UPDATE (046) num único deploy | Dev | **Sim** na Onda 2.3 |

---

## O que esta decisão **não** autoriza

- Aplicação de migrations no Hosted  
- Execução de `FASE_A43_2_SQL_PROPOSTO_NAO_EXECUTAR.sql` (partes DDL)  
- Deploy de Edge Functions  
- Alteração de secrets  
- Testes remotos que criem/alterem usuários reais  
- Commit, push ou merge automáticos  

---

## Caminho para **A — GO preparação local** (próximo marco)

Quando **C1–C7** estiverem atendidas (ou C4 aceita formalmente com risco documentado), reclassificar para:

**A — GO PARA PREPARAÇÃO DE IMPLEMENTAÇÃO LOCAL**

com Hosted apply ainda exigindo **GO explícito separado** (“FASE IMPLEMENTAÇÃO / JANELA DE MUDANÇA”).

---

## Caminho para **C — NO-GO**

Seria aplicável se:

- Reference ID divergisse do esperado, ou  
- `link_staff` ausente no Hosted **e** convites staff fossem críticos sem plano B, ou  
- Evidência de dependência externa obrigatória em RPC P0 sem substituto.

**Estado atual:** **não** atingido — riscos são gerenciáveis com condições C1–C7.

---

## Vulnerabilidades P0 que permanecem no Hosted (até implementação)

1. `create_auth_user` executável por anon/authenticated  
2. `insert_user_profile_after_signup` idem  
3. Policy INSERT `WITH CHECK (true)`  
4. Ausência de proteção BEFORE INSERT efetiva  
5. Superfície combinada grants coluna (narrativa H-06) + gap INSERT  

---

## Próxima etapa recomendada

1. Responsável executa `docs/sql/FASE_A43_3_CONSULTAS_READONLY_PENDENCIAS.sql` (um bloco por vez) e anexa resultados.  
2. Revisão rápida A43.3.1 (opcional) ou **GO de implementação local** com migration patch (046+018+REV Onda 1).  
3. Só após testes locais + novo GO: janela Hosted (Onda 1 → validação → Onda 2 sequencial).

---

**Declarado:** nenhuma alteração foi aplicada no ambiente remoto nesta fase.

---

## Atualização pós-paste (2026-12-11)

Evidências: `FASE_A43_3_EVIDENCIAS_HOSTED_PASTE.md`

| Condição | Estado |
|----------|--------|
| **C1** Grants / F-EXIST / RLS / CHECK | **Atendida** (paste blocos 1–13) |
| **C2** Dashboard Reference ID | **Pendente** confirmação visual |
| **C3** `link_staff` | **Atendida com achado:** função **AUSENTE** — exige plano: aplicar **025b** (ou desabilitar convite staff) **antes** de considerar multi-academia staff em produção |
| **C4** Logs RPC P0 | **Pendente** |
| **C5–C7** Patch implementação | **Pendente** (fase código/migration local) |

**Classificação mantida:** **B — GO CONDICIONAL**

**Novo risco operacional P1:** `inviteService.acceptInvite` para staff falha no Hosted atual (RPC inexistente). Não impede Onda 1 (REVOKE P0), mas impede “cadastro staff por convite” até migration **025b**.

**Grants:** narrativa H-06 **confirmada**; `TRUNCATE` efetivo para `anon`/`authenticated` reforça prioridade da Onda 2 (RLS/trigger), não só REVOKE de RPCs.