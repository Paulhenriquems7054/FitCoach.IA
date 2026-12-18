# FASE IA-A.5.6 — Auditoria READ-ONLY de integração do AI Gateway e preparação do Coach Virtual

**Data:** 2025-12-15  
**Modo:** READ-ONLY — sem alteração de código, SQL, Hosted, BYOK ou deploy.  
**Base:** IA-A.5.5-R4 (migration 054 local validada: 25 SQL, Jest, build).

**Supabase:** projeto compartilhado dev/prod; **054 não aplicada no Hosted** nesta auditoria. Nenhuma RPC remota executada.

---

## 1. Resumo executivo

| Pergunta | Resposta |
|----------|----------|
| O AI Gateway está pronto para o Coach Virtual **com segurança multi-vínculo**? | **Parcialmente.** A **cadeia Gateway + RPC 054** existe e está testada localmente, mas **quase nenhum fluxo de conversação do produto** a utiliza hoje. |
| O backend resolve contexto de forma autoritativa? | **Sim, na RPC `resolve_coach_context` (054 local)** — quando chamada via `resolveCoachContext` → `GeminiBYOKProvider`. |
| O frontend pode forjar tenant? | **Não autoriza sozinho** via RPC (hint validado com `auth.uid()`), mas **fluxos legados** não consultam a RPC e **não carregam dados de tenant** no prompt — risco é **omissão de contexto**, não escalação típica via hint. |
| Histórico de conversas isolado por academia/personal? | **Não comprovado** — RAM no assistente/chatbot; IndexedDB `chatMessages` **sem** `companyId` / contexto e **sem uso** pelo `ChatbotPopup` atual. |
| BYOK intacto? | **Sim** nos caminhos auditados; credenciais via Edge; `invokeAiWithPolicy` inalterado nesta fase. |

**Recomendação objetiva (próxima etapa):** autorização humana para **(1)** aplicar 054 no Supabase compartilhado com checklist de grants/owner; **(2)** fase de **integração do Coach** (ex.: rotular conversas + migrar `ChatbotPopup` / `assistantService` para `completeAI` com hints derivados de UI validada, **sem** iniciar automaticamente IA-A.5.7).

**Veredito de preparação:** **Condicionada** — arquitetura de contexto **implementada localmente**, integração de produto **incompleta**.

---

## 2. Arquivos inspecionados

| Área | Caminhos principais |
|------|---------------------|
| Gateway | `services/ai/AIGateway.ts`, `AIProviderRegistry.ts`, `types.ts`, `validateAICompletionRequest.ts`, `index.ts` |
| Provider | `services/ai/providers/GeminiBYOKProvider.ts` |
| Contexto | `services/ai/context/AIContextBuilder.ts`, `coachContextHints.ts`, `validateAIContextScope.ts` |
| Coach RPC cliente | `services/coach/resolveCoachContextService.ts`, `resolvedCoachContextTypes.ts`, `coachContextErrors.ts` |
| BYOK | `services/invokeAiWithPolicy.ts`, `services/aiGatewayService.ts` (referenciado) |
| Piloto Gateway | `services/geminiService.ts` (`getAICoachTip`) |
| Legado IA texto | `chatbot/services/geminiService.ts`, `services/assistantService.ts` |
| UI conversação | `chatbot/components/ChatbotPopup.tsx`, `components/chatbot/TrainingCoachAssistant.tsx`, `components/ChatAssistant.tsx` |
| Persistência | `services/databaseService.ts` (`chatMessages`) |
| SQL local | `supabase/migrations/054_resolve_coach_context.sql` |
| Testes | `services/ai/__tests__/`, `services/coach/__tests__/`, `services/__tests__/studentAiPolicy.test.ts` |
| Docs fases | `FASE_IA_A5_4` … `FASE_IA_A5_5_R4` |

---

## 3. Arquitetura atual comprovada

```text
[ÚNICO fluxo completeAI em produção — COMPROVADO]
getAICoachTip (geminiService.ts)
  → completeAI({ providerId: gemini_byok, scope: student_personal })
    → AIGateway.completeAI
      → GeminiBYOKProvider.complete
          → coachContextHintsFromScope → intent student_self
          → resolveAIContextAuthorized → resolveCoachContext (RPC 054 quando no DB)
          → scopeInstruction no system prompt
          → invokeAiWithPolicy (BYOK + assertStudentAiPolicyOrThrow)

[Fluxos majoritários de chat — COMPROVADO legado]
ChatbotPopup / TrainingCoachAssistant
  → chatbot/geminiService OU assistantService
      → invokeAiWithPolicy (direto)
      → SEM resolve_coach_context
      → SEM completeAI
```

**Evidência `completeAI`:** `grep` em `*.ts` — apenas `services/geminiService.ts` (produção) + testes.

**Evidência RPC no provider:** `GeminiBYOKProvider.ts` L26 — `resolveAIContextAuthorized` **antes** de `invokeAiWithPolicy` L32.

**`validateAIContextScope`:** exportado em `services/ai/index.ts` L33; **não referenciado** por `GeminiBYOKProvider` nem `AIGateway` (substituído por RPC na trilha Gateway).

---

## 4. Fluxos integrados ao AI Gateway

| Fluxo | Entrada | Contexto 054 | BYOK |
|-------|---------|----------------|------|
| `getAICoachTip` | `HomePage.tsx` → `geminiService.getAICoachTip` | Sim (via `student_self`) | Sim |
| Testes Jest | `aiGateway.test.ts` | Mock `resolveCoachContext` | Mock `invokeAiWithPolicy` |

**Dependência 054:** em runtime real, `resolveCoachContextService` chama `supabase.rpc('resolve_coach_context')` — **falha** com `COACH_CONTEXT_RPC_UNAVAILABLE` se a função não existir no Hosted (`resolveCoachContextService.ts` L97–102). Piloto cai em mensagem estática offline-like (`geminiService.ts` catch `StudentAiPolicyError` / BYOK).

---

## 5. Fluxos ainda legados (sem Gateway / sem RPC 054)

| Fluxo | Arquivo | IA | Autorização contexto |
|-------|---------|-----|----------------------|
| Chat popup principal | `chatbot/components/ChatbotPopup.tsx` → `sendMessageToGemini` | `invokeAiWithPolicy` (`feature: chat`) | Só BYOK aluno (`assertStudentAiPolicyOrThrow`); personalidade no **prompt**; `usageLimitService` para cotas texto/voz UI |
| Assistente layout | `TrainingCoachAssistant` → `assistantService` | `invokeAiWithPolicy` (`assistant_chat`, imagem, TTS, live…) | BYOK; histórico **RAM** `conversationHistory` (L102–104) |
| Moderação | `services/geminiService.moderateContent` | `invokeAiWithPolicy` | BYOK + `expectedUserId` |
| Análise progresso | `services/geminiService.analyzeProgress` | `invokeAiWithPolicy` | BYOK |
| Relatório / wellness | `generateWeeklyReport`, `generateWellnessPlan` | Offline local (sem IA cloud nestes trechos auditados) | N/A |
| Voz / maps / grounded | `chatbot/services/geminiService.ts` | `invokeAiWithPolicy` | BYOK |
| Grupos | `groupService.getChatMessages` | Supabase grupo — fora BYOK Coach | Separado |

**Divergência de autorização:** trilha Gateway valida **vínculo multi-tenant** na RPC; trilha legada valida **elegibilidade BYOK individual** e, em parte da UI, **cotas** (`checkTextUsage` em `ChatbotPopup.tsx` L22) — **modelos diferentes**, não equivalentes.

---

## 6. Análise dos oito cenários multi-vínculo

Referência de resolução quando **054 aplicada** e **fluxo usa `completeAI`** (comportamento comprovado por SQL local R2–R4). Quando o fluxo é **legado**, a coluna “Na UI hoje” prevalece.

| # | Cenário | RPC 054 (`student_self` / intents) | Na UI hoje (chat/assistente) |
|---|---------|-----------------------------------|------------------------------|
| 1 | Aluno **uma** academia (licença MT) | `student_company` se 1 licença sem hint (D1) | Legado: **sem** tenant no prompt; cotas podem usar perfil/links em outros serviços |
| 2 | Aluno academia **+** personal | MT resolve academia; **personal** → `PERSONAL_CLIENT_LINK_NOT_PROVEN` se intent PT | Personal **não modelado** na RPC; chat não distingue |
| 3 | Aluno **2+** contextos empresariais | `AMBIGUOUS_COMPANY` sem hint; com hint válido → empresa escolhida | Legado: não envia `companyId` ao BYOK |
| 4 | PT com tenant próprio | Staff: `staff_company` + membership `personal_trainer`; aluno em PT: **não comprovado** | Não integrado |
| 5 | PT que também trabalha em academia | Staff memberships múltiplas → D4 `AMBIGUOUS_COMPANY` sem hint | Não integrado |
| 6 | Professor/instrutor | `staff_company`; **sem** `coach.view_company_students_meta` (D5) | Assistente/chat não usa intent staff |
| 7 | Vínculo encerrado | Licença/membership `revoked` / legado inativo → códigos negativos | BYOK pode ainda passar se aluno elegível; **sem** checagem 054 |
| 8 | Sem vínculo empresarial | `student_b2c` | Compatível com fluxo legado B2C |

**Frontend não forja permissões RPC:** `resolveCoachContextService` não envia `user_id`; hint não substitui `auth.uid()` (054 + teste 99 SQL).

**Frontend pode enviar `scope.companyId` no Gateway** (`AICompletionRequest.scope`) — tratado como **hint** apenas; piloto usa `student_personal` sem `companyId`.

---

## 7. Histórico e isolamento de conversas

| Armazenamento | Onde | Escopo / tenant | Evidência |
|---------------|------|-----------------|-----------|
| RAM `messages` | `ChatbotPopup.tsx` L64, reset L88–91 | Nenhum `companyId`; troca personalidade reinicia system message | Inspeção estática |
| RAM `conversationHistory` | `assistantService.ts` L102–104, `buildPromptWithHistory` L163–169 | Máx. 8 turnos; **sem** tenant | Inspeção |
| IndexedDB `chatMessages` | `databaseService.ts` L52–56, L1282–1319 | Só `message` + `createdAt`; **sem** userId/tenant | Inspeção |
| Uso IndexedDB no chatbot | — | **`saveChatMessage` / `getChatMessages` não chamados** por `ChatbotPopup` (grep só `migrationService`) | grep |

**Conclusão:** **não há isolamento** entre conversas de contextos empresariais distintos; troca de academia ativa na UI **não** particiona histórico do Coach. Risco: **vazamento de contexto conversacional no prompt** (não vazamento de dados de outros usuários no Postgres via RPC).

---

## 8. Análise de segurança (autorização)

| Controle | Gateway + 054 (local) | Fluxos legados |
|----------|-------------------------|----------------|
| Identidade | `auth.uid()` na RPC | `getUser()` + JWT em `invokeAiWithPolicy` |
| Vínculo ativo | `company_licenses` / `memberships` / links legados | Não na chamada IA |
| Assinatura legada | Fail-closed R4 | N/A |
| Papéis staff | `permitted_actions` na RPC | N/A |
| Hint inválido | `LICENSE_NOT_FOUND`, `MEMBERSHIP_NOT_FOUND`, etc. | N/A |
| Fail-closed RPC | `CoachContextError` → sem Gemini (`aiGateway.test.ts`) | Erros BYOK; sem bloqueio por tenant |
| `activeHat` / sessionStorage | **Não usados** como prova na RPC | Podem afetar **outras** telas; não provam contexto IA legado |

**Exposição dados outro aluno/empresa via RPC:** mitigada por filtros `uid` em 054 (R3/R4); **não revalidada no Hosted**.

**Dados de outros alunos:** RPC **não retorna** listas de alunos; `coach.view_company_students_meta` é permissão simbólica — **sem tools** que busquem alunos no Gateway atual.

---

## 9. Análise BYOK

| Item | Evidência |
|------|-----------|
| Sem chave no cliente | `getApiKey` retorna `null` (`geminiService.ts` L28–30) |
| Política fail-closed | `assertStudentAiPolicyOrThrow` + RPC `assert_student_ai_individual_access` (`invokeAiWithPolicy.ts` L73–109) |
| `expectedUserId` | Opcional; mismatch → `STUDENT_AI_PROFILE_MISMATCH` (testes `studentAiPolicy.test.ts`) |
| Transporte | `invokeAiProxy` após política (L137–143) |
| Cotas | `invokeAiWithPolicy` **não debita** cotas academia (comentário L135–136); UI chat usa `usageLimitService` separadamente |
| Fallback silencioso para outro provider | `AIProviderRegistry` sem fallback automático (comentário `AIGateway.ts` L16–17) |

**Não modificado nesta auditoria.**

---

## 10. Dependências da migration 054

### 10.1 Tabelas (detecção `to_regclass`)

| Tabela | Uso |
|--------|-----|
| `company_licenses` | Aluno MT (`student_company`, `student_self`) |
| `company_memberships` | `staff_company` |
| `student_academy_links` | Legado aluno |
| `academy_subscriptions` | Validação fail-closed legado (R4) |

**Migrations referenciadas no cabeçalho 054:** 023 (licenças/seat_role), 013–014 (legado), 040 implícito (memberships role CHECK alinhado no SQL).

### 10.2 Grants / execução

- `REVOKE ALL` PUBLIC/anon; `GRANT EXECUTE` → `authenticated` (final 054).
- **Owner esperado em deploy:** tipicamente `postgres` / role migrator (evidência banco local R4).
- **SECURITY DEFINER:** leitura com privilégios do owner; isolamento por predicados `auth.uid()`.

### 10.3 Comportamento sem `student_academy_links` / sem legado

Se `v_has_legacy = false` e sem licenças MT, `student_self` → **`student_b2c`** (054 L406–418).

| Implicação | Avaliação |
|------------|-----------|
| Instalação só MT (sem tabelas legado) | Coerente: B2C ou MT. |
| Aluno **só** legado B2B em ambiente **sem** tabela de links | RPC retorna **B2C** — **incompatível** com intenção B2B; risco de **contexto subdeclarado** (não escalação). |
| Hosted com legado real | Comportamento depende de schema aplicado — **não auditado remotamente**. |

**Decisão R4:** ausência de assinatura/tabela → **nega** legado; ausência de tabela de **links** → **não nega**, pode cair em B2C — **ressalva arquitetural** para revisão humana antes de deploy em projeto compartilhado.

---

## 11. Riscos e vulnerabilidades

| ID | Risco | Criticidade | Tipo |
|----|-------|-------------|------|
| R1 | Coach conversacional **fora** da RPC 054 | **Alta** | Integração |
| R2 | Histórico sem etiqueta de tenant | **Alta** | Privacidade produto |
| R3 | 054 **não** no Hosted — piloto Gateway quebra ou ignora contexto | **Alta** | Operacional |
| R4 | `student_b2c` quando legado esperado mas schema ausente | **Média** | Semântica |
| R5 | Personal aluno não resolvido (`PERSONAL_CLIENT_LINK_NOT_PROVEN`) | **Média** | Produto |
| R6 | `validateAIContextScope` órfão — confusão / reuso futuro indevido | **Baixa** | Manutenção |
| R7 | Cotas UI (`usageLimitService`) vs BYOK — dupla política | **Média** | Consistência |
| R8 | SECURITY DEFINER no Hosted não verificado | **Média** | Até deploy |

Nenhuma falha nova de **bypass de RPC** identificada na trilha Gateway **quando 054 está aplicada**.

---

## 12. Testes executados e resultados

| Comando | Resultado | Nota |
|---------|-----------|------|
| `npm test -- services/coach/__tests__/ services/ai/__tests__/ services/__tests__/studentAiPolicy.test.ts` | **6 suites, 54 tests PASS** | Incl. Gateway, contexto, BYOK |
| `npm run build` | **PASS** | Vite |
| SQL 054 | **Não reexecutado** nesta fase (R4 já registrou 25/25); sem alteração de SQL | READ-ONLY |
| RPC / dados Hosted | **Não executado** | Restrição |

**TypeScript global:** não reexecutado até conclusão nesta sessão; fases anteriores documentam dívida fora de `services/ai` e `services/coach`. Nenhum arquivo TS alterado na 5.6 — **sem erros novos introduzidos**.

---

## 13. Pendências por criticidade

### Bloqueadoras (antes de Coach multi-vínculo em produção)

1. Aplicar **054** no Supabase compartilhado com janela controlada + verificação `\df+` / grants.
2. Integrar **fluxos de conversa** (`ChatbotPopup`, `assistantService`) ao `completeAI` + hints alinhados à UI (empresa ativa validada).
3. Modelar ou adiar **personal aluno** explicitamente.

### Altas

4. Etiquetar persistência/histórico (`conversationId`, `context_kind`, `company_id` autorizado).
5. Definir comportamento quando **ActiveCompany** ≠ resolução RPC (fail-closed na UI).

### Médias

6. Remover ou depreciar formalmente `validateAIContextScope` na documentação de entrada.
7. Avaliar fail-closed quando `v_has_legacy=false` mas produto espera B2B legado.

### Baixas

8. Estender cobertura Jest E2E com RPC real (opcional, pós-staging).

---

## 14. Próxima fase recomendada

**Não iniciar IA-A.5.7 automaticamente.**

Sequência sugerida para aprovação humana:

1. **Gate de deploy 054** no projeto Supabase compartilhado (checklist R3/R4 + smoke `resolve_coach_context` com JWT de teste).
2. **Fase de integração Coach** (nome a definir: ex. IA-A.5.7): conversas etiquetadas, migração incremental do chat para Gateway, sem Ollama/RAG.
3. Manter BYOK e `invokeAiWithPolicy` como única saída para inferência.

---

## Conclusões com evidência (amostra)

| Afirmação | Evidência |
|-----------|-----------|
| Só um chamador `completeAI` em produção | `grep completeAI(` → `services/geminiService.ts` |
| RPC antes do BYOK no provider | `GeminiBYOKProvider.ts` L26 vs L32 |
| Chat não usa RPC | `chatbot/services/geminiService.ts` `sendMessageToGemini` L87 — só `invokeAiWithPolicy` |
| Histórico assistente sem tenant | `assistantService.ts` L102–104 |
| IndexedDB chat sem tenant | `databaseService.ts` `DBChatMessage` L52–56 |

---

*Auditoria IA-A.5.6 encerrada. Aguardar revisão e autorização expressa para deploy 054 e fase de integração seguinte.*