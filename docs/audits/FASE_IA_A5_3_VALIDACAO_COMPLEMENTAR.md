# FASE IA-A.5.3 — Validação complementar (READ-ONLY)

**Data:** 2025-12-14  
**Referências:** [`FASE_IA_A5_3_IMPLEMENTACAO_AI_GATEWAY.md`](./FASE_IA_A5_3_IMPLEMENTACAO_AI_GATEWAY.md), [`FASE_IA_A5_2_ESPECIFICACAO_ARQUITETURA_PROVEDORES_IA.md`](./FASE_IA_A5_2_ESPECIFICACAO_ARQUITETURA_PROVEDORES_IA.md)

**Escopo:** auditoria sem alteração de código, SQL, Hosted ou Git remoto.

---

## 1. Resumo executivo

| Área | Conclusão |
|------|-----------|
| **Contratos + Gateway + BYOK** | **COMPROVADO** — delegação única a `invokeAiWithPolicy`; sem fallback; sem credenciais/PG no módulo `services/ai/`. |
| **Contexto multi-vínculo** | **PARCIALMENTE COMPROVADO** — `companyId` validado via RPC de links; `student_personal` sem validação de vínculo; rótulos `student_academy` vs `student_personal_trainer` não divergem na checagem. |
| **Piloto `getAICoachTip`** | **COMPROVADO** com **mudança menor** — inclusão de `systemInstruction` de escopo no payload Gemini. |
| **TypeScript global** | **Falha** — erros em componentes legados e em `__tests__`; **módulos de produção `services/ai/` (exceto testes) sem erros reportados no filtro `tsc`**. |
| **Testes IA-A.5.3** | **25 passed** (gateway + policy BYOK). |
| **Build** | **SUCCESS** (`npm run build`). |
| **Git** | **NÃO COMPROVADO** — `git.exe` retorna `BUG (fork bomb)` neste ambiente; `.git` existe (`Test-Path` = True). |

**Classificação geral da fase IA-A.5.3:** **aceita como fundação**, com pendências de contexto (semântica academia/personal) e de baseline TypeScript/Git no ambiente do operador.

---

## 2. Auditoria dos contratos

**Nota de caminho:** `GeminiBYOKProvider` está em `services/ai/providers/GeminiBYOKProvider.ts` (não na raiz `services/ai/`). `AIContextBuilder` está em `services/ai/context/AIContextBuilder.ts`.

| Evidência | Arquivo | Achado |
|-----------|---------|--------|
| `AIProviderId`, `AIContextScope`, `AICompletionRequest/Response` | `services/ai/types.ts` L7–58 | Alinhado à spec 5.2 |
| Sem API key nos tipos | `types.ts` | **COMPROVADO** |
| Validação de request | `validateAICompletionRequest.ts` L8–17, L19–33 | Só `gemini_byok` operacional |
| Interface `AIProvider` | `services/ai/AIProvider.ts` | **COMPROVADO** |
| Export público | `services/ai/index.ts` | `completeAI` + tipos |

**Divergência spec 5.2:** contrato conceitual incluía escopo `staff` — **não implementado** (apenas `student_*`); coerente com escopo da 5.3, documentado na implementação.

---

## 3. Auditoria Gemini BYOK

| Requisito | Evidência | Status |
|-----------|-----------|--------|
| Registry só BYOK habilitado | `AIProviderRegistry.ts` L17–19 bootstrap `geminiBYOKProvider` | **COMPROVADO** |
| Sem fallback automático | `AIGateway.ts` L14–16; `validateAICompletionRequest` rejeita `ollama` | **COMPROVADO** |
| Delegação exclusiva | `GeminiBYOKProvider.ts` L33 — única inferência: `invokeAiWithPolicy` | **COMPROVADO** |
| Policy inalterada | `invokeAiWithPolicy.ts` L137–143 — `assertStudentAiPolicyOrThrow` + `invokeAiProxy` | **COMPROVADO** |
| Gateway sem credenciais | `grep getSupabaseClient|invokeAiProxy` em `services/ai/**` → **0** (produção) | **COMPROVADO** |
| Modelo sem PG | Módulo `services/ai/` não importa tabelas/RPC de dados de treino | **COMPROVADO** |

`GeminiBYOKProvider` importa `authService` apenas para perfil no `resolveAIContext` (parâmetro `_profile` não usado para autorização de tenant — ver §4).

---

## 4. Auditoria contexto multi-vínculo

### 4.1 Perguntas com classificação

| # | Pergunta | Classificação | Evidência |
|---|----------|---------------|-----------|
| 1 | Quem determina identidade autenticada? | **COMPROVADO** | `invokeAiWithPolicy` → `supabase.auth.getUser()` + perfil com match de id (`invokeAiWithPolicy.ts` L42–67, L78–82). Edge `ai-proxy` repete gate JWT (fora do escopo deste diff, inalterado). |
| 2 | `companyId` manipulável pelo frontend? | **COMPROVADO** (enviável) + **COMPROVADO** (não autoriza sozinho) | `scope.companyId` vem no `AICompletionRequest` (`types.ts` L13–14); validação em `validateAIContextScope.ts` L45–53 chama `getUserCompanyLinks()` + `userHasCompanyAccess`. |
| 3 | Validação em contexto autenticado? | **COMPROVADO** | `getUserCompanyLinks` usa `getSupabaseClient()` + RPC com sessão (`userCompanyLinksService.ts` L24–25). BYOK só após policy, que exige auth. |
| 4 | Comprova vínculo real usuário–empresa? | **COMPROVADO** (licença aluno ativa) | `userHasCompanyAccess` exige `student_license`, `status === 'active'`, `seatRole` student (`userCompanyLinksService.ts` L76–86). |
| 5 | `student_personal` com validação equivalente? | **PARCIALMENTE COMPROVADO** | `validateAIContextScope.ts` L29–30 retorna sem RPC; elegibilidade depende de `assertStudentAiPolicyOrThrow` no BYOK. Não há prova de “modo pessoal” vs vínculos academias além do texto no system prompt. |
| 6 | Aluno academia + personal — contexto indevido? | **PARCIALMENTE COMPROVADO** | Uma solicitação = um `companyId` validado; não funde dois tenants (`validateAIContextScope.ts` L55–58). Piloto usa `student_personal` (`geminiService.ts` L118). **Risco:** `student_academy` e `student_personal_trainer` com o **mesmo** `companyId` válido passam a mesma checagem — rótulo não altera dados carregados (ainda não há tools). |
| 7 | Ampliar contexto só mudando parâmetros? | **PARCIALMENTE COMPROVADO** | `companyId` falso → `AI_CONTEXT_UNAUTHORIZED`. `student_personal` não exige `companyId` — não abre dados de academia via scope (não há tools). Injeção via `systemInstruction` no request ainda possível no provider (campo do cliente) — mitigação atual só no piloto (não passa `systemInstruction`). |
| 8 | Respeita permissões existentes? | **PARCIALMENTE COMPROVADO** | BYOK policy **COMPROVADO**. Escopo tenant **COMPROVADO** para companyId. **Não** usa `activeHat` nem `resolveValidatedStudentCompanyId` — spec 5.2 pedia alinhamento futuro; **não** expande RLS, mas **não** substitui regras staff. |

### 4.2 Limitações identificadas (não corrigidas nesta auditoria)

- **`activeHat` ignorado** no gateway — intencional nesta fase, mas aluno pode declarar `student_academy` + `companyId` da academia A enquanto UI está em outro hat (se BYOK permitir).
- **Sem ferramentas** — contexto sensível ainda não é injetado; risco é **futuro** ao conectar `AIToolGateway`.

---

## 5. Auditoria integração piloto (`getAICoachTip`)

**Arquivo:** `services/geminiService.ts` L91–135.

| Aspecto | Antes (direto `invokeAiWithPolicy`) | Agora | Mudança funcional? |
|---------|-------------------------------------|-------|-------------------|
| Pré-check offline / elegibilidade cliente | `isOnline`, `isEligibleStudentForIndividualAi` | Igual L95–102 | Não |
| Policy BYOK | `invokeAiWithPolicy` + `expectedUserId` | Via `completeAI` → provider → **mesma** policy | Não |
| Feature / model / prompt | `coach_tip`, `gemini-1.5-flash`, mesmo prompt | Igual | Não |
| Cotas legado | Não usava `checkTextUsage` | Não usa | Não |
| Erros | `StudentAiPolicyError`, `ByokError` → mensagens locais | Igual L124–130 | Não |
| Saída | `text` string | `text` de `AICompletionResponse` | Não |
| **System instruction** | Ausente | Adicionada linha de escopo (`GeminiBYOKProvider` + `scopeInstruction`) | **Sim — menor** (pode alterar levemente o tom da dica Gemini) |

**Chamadores:** `HomePage` via `getAICoachTip` — contrato público da função inalterado (`Promise<string>`).

**Único consumidor de `completeAI` em produção:** `grep` confirma só `geminiService.ts` (exceto testes).

---

## 6. Investigação falhas TypeScript

**Comando:** `npx tsc --noEmit` (2025-12-14 neste ambiente).

**Baseline anterior à IA-A.5.3:** **NÃO COMPROVADO** (sem log de `tsc` pré-fase arquivado).

### 6.1 `components/ErrorBoundary.tsx`

| Erro | Causa provável | Alterado na IA-A.5.3? | Relação com IA-A.5.3 |
|------|----------------|----------------------|----------------------|
| `state` / `setState` / `props` inexistentes em `ErrorBoundary` | `tsconfig.json` L13–15 define `"types": ["node"]` apenas — **sem `@types/react`** em `devDependencies` (`package.json`); classe `extends Component<Props, State>` perde tipagem React. | **Não** | **NÃO COMPROVADO** preexistente; **sem evidência** de causalidade com `services/ai/`. |
| `window.errorTracking` | Declaração global ausente | **Não** | Idem |

### 6.2 `components/ImageUploader.tsx` (L71)

| Erro | Causa provável | Versão | IA-A.5.3 |
|------|----------------|--------|----------|
| `DropzoneOptions` exige `onDragEnter/Leave/Over` | Tipagem estrita `react-dropzone` **^14.3.8** com `tsconfig` + possível incompatibilidade com `DropzoneOptions` parcial | `package.json` L47 | **Não** alterado |

### 6.3 `components/LimitesUsageIndicator.tsx` (L246)

| Erro | Causa | IA-A.5.3 |
|------|-------|----------|
| `Expected 1-2 arguments, but got 3` em `logger.info` | `utils/logger.ts` L49 — `info(message, context?)` aceita **2** args; chamada passa objeto como 3º (`LimitesUsageIndicator.tsx` L246). | **Não** alterado |

### 6.4 `services/ai/__tests__/*.ts`

| Erro | Causa |
|------|-------|
| `jest` / `describe` / `expect` | `tsconfig` não inclui tipos Jest; testes rodam via **ts-jest**/`npm test` — falha só no `tsc` global. |

### 6.5 Código de produção `services/ai/` (excl. `__tests__`)

Filtragem `tsc` por `services/ai` **não listou** erros em `AIGateway.ts`, `types.ts`, `providers/GeminiBYOKProvider.ts`, `context/*` — **COMPROVADO** para o toolchain Vite (build OK).

---

## 7. Estado do Git

| Verificação | Resultado |
|-------------|-----------|
| `git` no PATH (sessão anterior) | **Falhou** — `git` não reconhecido |
| `Test-Path d:\FitCoach.IA-main\.git` | **True** |
| `C:\Program Files\Git\bin\git.exe` | **Existe**, porém execução retorna **`BUG (fork bomb): ... git.exe`** (exit 1) |
| `git status --short` | **Não executável** neste ambiente |

**Limitação documentada:** inventário de working tree via Git **indisponível**. Lista **manual** alinhada ao relatório de implementação:

**Criados:** `services/ai/**`, `docs/audits/FASE_IA_A5_3_*`  
**Modificados:** `services/geminiService.ts` (piloto)

---

## 8. Resultados dos testes

| Comando | Resultado |
|---------|-----------|
| `npm test -- services/ai/__tests__/ services/__tests__/studentAiPolicy.test.ts` | **3 suites, 25 tests PASS** |
| `npm run build` | **SUCCESS** (23.31s) |
| `npx tsc --noEmit` | **Falha** (centenas de erros projeto-wide; ver §6) |

---

## 9. Riscos encontrados

| Risco | Severidade | Nota |
|-------|------------|------|
| Escopo `student_academy` / `student_personal_trainer` equivalentes na validação | Baixa–média | Engenharia social / UX incorreta; sem tools ainda. |
| `student_personal` sem amarrar hat/company ativo | Média | Mitigado por BYOK aluno; não mitiga futuro Ollama. |
| `systemInstruction` opcional no request | Baixa | Piloto não envia; futuros chamadores podem vazar instruções. |
| Typecheck global vermelho | Média operacional | Build Vite passa; CI que use `tsc` falhará. |
| Git inoperante no shell | Baixa | Impede verificação automática de diff. |

---

## 10. Pendências

1. Smoke E2E BYOK com piloto em browser.  
2. Diferenciar validação academia vs personal (regra de negócio + links).  
3. Integrar `activeHat` / `resolveValidatedStudentCompanyId` no builder.  
4. Corrigir dívida TS (`@types/react`, logger.info, dropzone) — **fora desta auditoria**.  
5. Reparar ambiente Git local ou usar outro host para `status`.  
6. Migrar mais fluxos somente com autorização (IA-A.5.4).

---

## 11. Critérios de aceitação IA-A.5.3 (reavaliação)

| Critério | Classificação | Evidência |
|----------|---------------|-----------|
| Contratos tipados | **COMPROVADO** | §2 |
| Registry funcional | **COMPROVADO** | §3 + testes registry |
| GeminiBYOKProvider delega | **COMPROVADO** | `GeminiBYOKProvider.ts` L33 |
| AIGateway encaminha | **COMPROVADO** | `AIGateway.ts` + testes |
| Política BYOK não duplicada/enfraquecida | **COMPROVADO** | `invokeAiWithPolicy` inalterado |
| Sem fallback silencioso | **COMPROVADO** | §3 |
| Modelo sem acesso direto Supabase | **COMPROVADO** | §3 |
| Contexto não amplia permissões | **PARCIALMENTE COMPROVADO** | §4 (rótulos + `student_personal`) |
| Regressão BYOK testes | **COMPROVADO** | `studentAiPolicy.test.ts` PASS |
| Build | **COMPROVADO** | §8 |
| Typecheck global | **NÃO ATENDIDO** | §6 — dívida além de `services/ai` prod |
| Sem alteração remota | **COMPROVADO** | escopo auditoria |
| Sem commit/push | **COMPROVADO** | nenhuma operação git remota |

---

## 12. Encerramento

A implementação IA-A.5.3 **preserva o BYOK** e cumpre o desenho de gateway/provider para a fase atual. A validação complementar **não bloqueia** revisão humana, mas registra **lacunas de contexto** e **indisponibilidade de Git/typecheck global** no ambiente auditado.

**Não iniciar IA-A.5.4** sem autorização explícita.