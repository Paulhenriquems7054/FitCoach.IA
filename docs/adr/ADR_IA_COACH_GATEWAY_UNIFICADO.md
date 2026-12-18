# ADR — Coach Virtual unificado via AI Gateway

| Campo | Valor |
|-------|--------|
| **ID** | ADR-IA-COACH-001 |
| **Título** | Centralizar chat online do Coach no AI Gateway com contexto RPC 054 |
| **Status** | **Proposto** — decisão arquitetural **não implementada**; **não** homologada (RPC 054); aguarda **aprovação humana final** pós **IA-A.5.7.3** |
| **Data** | 2026-12-17 |
| **Fase** | IA-A.5.7 → **5.7.1** → **5.7.2** (auditoria) → **5.7.3** (fechamento documental) |
| **Relacionado** | IA-A.5.6.2 (auditoria), `054_resolve_coach_context.sql`, spec `docs/IA_A_5_7_ESPECIFICACAO_UNIFICACAO_COACH_VIRTUAL.md` |

---

## Contexto

O FitCoach.IA possui múltiplos caminhos de IA conversacional:

- Piloto **AI Gateway** (`completeAI` → `GeminiBYOKProvider`) usado por `getAICoachTip`.
- **TrainingCoachAssistant** (app principal via `Layout`) → `assistantService` → `invokeAiWithPolicy` direto, com histórico RAM global e tentativa Ollama via `iaController`.
- **ChatbotPopup** (app `chatbot/App.tsx`) → `chatbot/services/geminiService` → `invokeAiWithPolicy`, com `usageLimitService` no componente.

A RPC **`resolve_coach_context` (migration 054)** define autorização multi-vínculo no Postgres, mas o chat de produção **não** a consome. Evidência catálogo Hosted (**IA-A.5.7.6**, [`IA_A_5_7_6_RESULTADOS_2026-12-18.md`](../audits/IA_A_5_7_6_RESULTADOS_2026-12-18.md)): função **presente** e **compatível** com 054 R4 (H1–H6 READ-ONLY; H7/H8 pendentes). Isso **não** substitui homologação §18 completa nem autoriza re-apply (**P7**).

Políticas MASTER **055–059** (`check_company_operational_access`) endurecem acesso operacional de academias, sem integração ao pipeline de mensagens de IA.

---

## Problema arquitetural

1. **Autorização de tenant** não é uniforme: BYOK individual (`invokeAiWithPolicy`) ≠ contexto institucional (054).
2. **Duplicação** de serviços Gemini e de UI (`assistantService` vs `chatbot/geminiService`).
3. **Histórico** em `assistantService` é módulo-global, sem separação `contextKey` / `conversationId`.
4. **Cotas** institucionais (`novoAiAccessService`) não estão no Gateway; `ChatbotPopup` usa `usageLimitService` legado.
5. **Staff / professor** não têm fluxo Coach definido na política BYOK atual de aluno.

---

## Decisão

1. **Centralizar o chat online do Coach** na cadeia abaixo. **IA-A.5.8** cobre **somente mensagens textuais**; voz, TTS, visão e live audio ficam **fora** do corte inicial e **não** podem contornar Gateway/054/autorização quando forem migrados (fases próprias).

   `UI → assistantService → completeAI → GeminiBYOKProvider → RPC 054 → [gate operacional 059 — somente IA-A.5.11, não implementado no chat até lá] → invokeAiWithPolicy → ai-proxy`.

2. **`assistantService`** é fachada de orquestração: chama **apenas** `completeAI` (online BYOK). **Proibido** na fachada: RPC 054, RPC 059, ou qualquer autorização institucional que dependa de `companyId` ainda não validado pelo provider.

3. **`resolveCoachContext` (054)** é invocado **somente** dentro de `GeminiBYOKProvider` (via `resolveAIContextAuthorized`), **uma vez** por mensagem — sem duplicar na fachada.

4. **Ollama** permanece em **`iaController` / `localAIService`**, acionado apenas por **escolha explícita** do usuário na UI; respostas locais **não** passam pela RPC 054 nem carregam rótulo de contexto institucional validado.

5. **Histórico:** `contextKey` = isolamento (`userId` + `contextKind` + `companyId|null`); `conversationId` = thread individual (várias por `contextKey`). **5.8:** RAM obrigatório por `contextKey`; **5.10:** persistência ampliada.

6. **IA-A.5.8 (primeiro corte):** apenas **alunos elegíveis** (B2C + institucional 054). Staff/professor/personal **sem** acesso implícito; intent `staff_company` na 054 **≠** autorização de IA.

7. **Gate `check_company_operational_access` (059):** integração no fluxo de mensagens **prevista apenas para IA-A.5.11** (provider, após 054). **Não** faz parte de 5.8–5.10; **não** constitui comportamento já implementado no chat.

8. **Unificação / IA-A.5.8 bloqueadas** até homologação formal da **054** (runbook **§18**: mínimo **H1, H2, H3, H4, H6, H7, H8** + **H5** na auditoria técnica). Existência da função (H1) ou comparação de corpo (H5) **não** substituem evidência de **segurança (H2)** ou **permissões (H3)**. **Não presumir** apply (P7 pendente).

9. **Escopo modal 5.8:** apenas chat **textual**; multimodal em fases posteriores com a mesma cadeia autorizada — sem atalhos paralelos.

10. **Não alterar** Cakto, Stripe, webhooks, nem regras MASTER 055–059 nesta linha.

---

## Alternativas consideradas

| Alternativa | Motivo de rejeição |
|-------------|-------------------|
| Manter `invokeAiWithPolicy` direto no chat e só adicionar `companyId` no prompt | Não autoriza no servidor; viola decisão 6–8 de produto |
| Reativar `validateAIContextScope` (cliente + `get_user_company_links`) | Duplica e conflita com 054; auditoria 5.6.2 marcou como órfão |
| Fallback silencioso Ollama → BYOK no Gateway | Viola decisão de produto (Ollama não é fallback do Gemini) |
| Unificar só `TrainingCoachAssistant` e deprecar `ChatbotPopup` imediatamente | Aceita como **fase 5.9** gradual, não big-bang |
| Nova RPC de chat histórico no Supabase na primeira sprint | Escopo grande; estratégia incremental (memória → IndexedDB → Supabase) |

---

## Justificativas

- Reuso do **Gateway e provider** já testados (Jest + harness SQL 054).
- Alinhamento com **fail-closed** documentado em 054 e `resolveCoachContextService`.
- Separação clara: **elegibilidade BYOK** vs **contexto institucional** vs **operacional MASTER**.
- Migração por **feature flag** e fases 5.8–5.12 reduz risco em ambiente dev/prod compartilhado.

---

## Consequências positivas

- Um contrato de entrada (`AICompletionRequest`) para novas features de Coach.
- Contexto multi-academia resolvido no Postgres quando 054 estiver ativa.
- Base para integrar cotas e gate operacional em fases dedicadas (5.11).
- Redução de duplicação entre `chatbot/services/geminiService` e `assistantService`.

---

## Consequências negativas

- **Latência** extra: RPC 054 em mensagens institucionais; gate **059** somente a partir de **IA-A.5.11** (quando integrado ao provider), não em 5.8.
- **054 obrigatória** no Hosted antes da unificação — dependência operacional.
- **Staff Coach** exige extensão de política (fora do `assertStudentAiPolicyOrThrow` atual).
- Refatoração ampla em `assistantService` e UIs; risco de regressão em voz/live.

---

## Riscos aceitos

- Período de **convivência** legado + Gateway sob feature flag.
- `ChatbotPopup` pode permanecer em app paralela até 5.9.
- Histórico IndexedDB legado (`chatMessages` sem tenant) permanece morto até migração explícita.

---

## Dependências externas

| Dependência | Estado assumido na spec |
|-------------|-------------------------|
| Edge **ai-proxy**, **ai-byok-credential** | Operacionais (BYOK) |
| Migrations **023**, **040** | Necessárias para 054 |
| Legado B2B (013–014) | Opcional; alunos só legado cobertos por intent `student_self` |
| **check_company_operational_access (059)** | RPC MASTER pode existir no Hosted (ver [`MASTER_035_POST_APPLY_HOMOLOGACAO.md`](../audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md)); **integração no chat IA = IA-A.5.11** — **não implementada** |
| Migration **054** no Hosted | Catálogo **CENÁRIO B** (5.7.6) — **não homologada** §18 (**H7/H8** pendentes; H6.5 NÃO VERIFICADO); re-apply **P7** não autorizado |

---

## Decisões pendentes (não comerciais)

| ID | Tema | Responsável |
|----|------|-------------|
| P1 | Staff/professor: estender `invokeAiWithPolicy` vs nova RPC de elegibilidade staff | Produto + engenharia |
| P2 | Momento exato do débito institucional (antes vs após sucesso do proxy) | Produto |
| P3 | Deprecar `usageLimitService` no popup vs mapear para `novoAiAccessService` | Produto |
| P4 | Persistência Supabase de histórico (fase pós-5.10) | Produto + DBA |
| P5 | Autorização P7 para apply 054 | Ops humano |
| P6 | Integrar Ollama como `AIProvider` registrado | Futura fase, se aprovada |

---

## Critérios de revisão futura

- Revisar este ADR após: (1) apply 054 homologada; (2) conclusão IA-A.5.8 com métricas de erro; (3) decisão sobre staff Coach (5.12).
- Rejeitar ou substituir se surgir RPC alternativa à 054 com mesmo contrato de segurança.

---

## Aprovação

Distinção obrigatória entre quatro estados (não confundir):

| Estado | Situação atual |
|--------|----------------|
| **Decisão arquitetural (este ADR)** | **Proposta** — redigida/revisada até **IA-A.5.7.3** |
| **Aprovação documental humana** | **Pendente** |
| **Homologação técnica RPC 054** (runbook §18, H1–H8) | **Parcial** — H1–H6 catálogo OK ([`IA_A_5_7_6_RESULTADOS_2026-12-18.md`](../audits/IA_A_5_7_6_RESULTADOS_2026-12-18.md)); **H7/H8** pendentes |
| **Autorização de implementação IA-A.5.8** | **Bloqueada** até aprovação documental + homologação 054 |

| Papel | Aprovação |
|-------|-----------|
| Especificação **IA-A.5.7.3** + este ADR | Pendente revisão humana final |
| Implementação **IA-A.5.8+** | **Não autorizada** |
| Apply migration **054** (P7) | **Não autorizada** neste pacote |

---

## Checklist documental (IA-A.5.7.x)

- [x] ADR alinhado à spec 5.7.1 / fechamento 5.7.3  
- [x] Escopo 5.8 **texto-only**; multimodal fora + sem contorno  
- [x] Gate **059** = **5.11** (não implementado no chat)  
- [x] Critérios homologação **054** = runbook **§18**  
- [ ] Aprovação humana final  
- [ ] Homologação **054** Hosted §18 **completa** (H7/H8 pendentes; ver [`IA_A_5_7_6_RESULTADOS_2026-12-18.md`](../audits/IA_A_5_7_6_RESULTADOS_2026-12-18.md))  
- [ ] Autorização **IA-A.5.8**  

**FIM ADR — IA-A.5.7.3. Aguardar aprovação humana. Não iniciar 5.8.**