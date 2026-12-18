# IA BYOK — Decisões consolidadas e escopo do Prompt 2

| Campo | Valor |
|-------|--------|
| **Data** | 2026-12-18 |
| **Fase** | Revisão pós-auditoria Prompt 1 → planejamento Prompt 2 |
| **Base** | [IA_BYOK_ATIVACAO_GUIADA_AUDITORIA.md](./IA_BYOK_ATIVACAO_GUIADA_AUDITORIA.md) |
| **Status** | **Documental — aguardando autorização explícita para implementação (Prompt 2)** |

**Declaração:** Este documento não altera código, migrations, Edge Functions, Hosted, secrets, deploy, commit ou push. Preserva alterações locais preexistentes em `Layout.tsx`, `TrainingCoachAssistant.tsx`, `studentAiProfile.ts` e correlatos.

---

## 1. Decisões de produto (aprovadas)

| # | Decisão |
|---|---------|
| P1 | Coach Virtual faz parte da proposta de valor; ativação **opcional**. |
| P2 | Aluno usa **chave Gemini própria** (BYOK). Consumo sujeito à conta Google. |
| P3 | **Sem** cobrança institucional de tokens / franquia academia nesta fase. |
| P4 | Treinos e demais recursos da plataforma **sem** exigir BYOK. |
| P5 | Reutilizar **integralmente** credenciais existentes (`ai-byok-credential`, `user_ai_credentials`, `invokeAiWithPolicy`, `ai-proxy`). |
| P6 | **Não** criar segundo Gateway nem segundo armazenamento de credenciais. |
| P7 | Textos jurídicos **informativos provisórios** (K5); não constituem aprovação jurídica definitiva. |
| P8 | Hosted **não** presumido atualizado (K6); homologação com alunos reais é fase posterior. |
| P9 | Unificação chat + RPC 054 / IA-A.5.8 **fora** do Prompt 2 (K7). |
| P10 | Comunicar que **Gemini Live / voz BYOK** não está operacional (K8). |

---

## 2. Decisões funcionais (K1–K8) — status

| ID | Decisão humana | Resolução para Prompt 2 |
|----|----------------|-------------------------|
| **K1** | Teste real via proxy autenticado | **Aprovado** — ver §4 (contrato do teste). |
| **K2** | UX híbrida `/minha-ia` + FAB | **Aprovado** — ver §3 (fluxo e navegação). |
| **K3** | Treinos sem BYOK | **Aprovado** — nenhuma mudança de gate de treino. |
| **K4** | Divergência perfil pós join code | **Documentar** — ver §6; **sem** alterar migrations/gates no Prompt 2. |
| **K5** | Textos jurídicos provisórios | **Aprovado** — expandir copy na página/wizard; manter `STUDENT_AI_INDIVIDUAL_TERMS_VERSION` existente. |
| **K6** | Não tocar Hosted | **Mantido**. |
| **K7** | RPC 054 / 5.8 fora do escopo | **Mantido** — `chatAllowed` continua `getStudentAiEligibility()`; não criar bypass de interface. |
| **K8** | Voz | **Mantido** — aviso explícito na UI do wizard e no modal do FAB. |

---

## 3. Escopo funcional definitivo do Prompt 2

### 3.1 Objetivo

Entregar a experiência **“Ativar meu Coach Virtual”** em três etapas guiadas, integrada à arquitetura BYOK atual, com **teste de conexão real** (não estrutural) e modelo UX **híbrido** (página + FAB).

### 3.2 O que o Prompt 2 **inclui**

1. **Página principal** `#/minha-ia` / `#/configuracoes/ia` (`AiCredentialsPage` evoluída ou composta com componente dedicado):
   - Título **“Ativar meu Coach Virtual”** (subtítulo legal opcional: “Minha IA (opcional)”).
   - Explicação: o que é, benefícios, opcionalidade, chave própria, limites Google, treinos sem IA, credencial privada, desativação.
   - **Etapa 1 — Obter minha chave:** link oficial https://aistudio.google.com/apikey + passos em linguagem simples.
   - **Etapa 2 — Configurar minha chave:** campo mascarado, toggle mostrar/ocultar, colar, validação vazio, substituição, cancelar; **sem** exibir chave completa após salvar (hint mascarado via status RPC); **consentimento** via RPC 050 existente (não duplicar formulário de termos).
   - **Etapa 3 — Testar minha conexão:** botão com estados UX definidos (§4).
   - **Pós-ativação:** estado “Coach configurado”, CTA para abrir Coach **somente se** política autorizar (`hasAiAccess` / `getStudentAiEligibility`), links para substituir chave e desativar IA (fluxos `revoke` / `opt-out` / `disableStudentAiIndividualFully` já existentes).
   - Aviso **voz:** Gemini Live indisponível no BYOK (`BYOK_LIVE_PENDING` / doc FASE 047.2-B).

2. **FAB do Coach** (`TrainingCoachAssistant` + `Layout` — **preservar** lógica local atual):
   - FAB permanece visível para aluno elegível conforme `showCoachForStudent` (perfil + `get_user_company_links`).
   - Se `chatAllowed === false`: modal de orientação com CTA único para **a mesma rota** de ativação (`/configuracoes/ia` ou `/minha-ia`, opcional `?wizard=1` / âncora `#ativar`).
   - **Não** duplicar formulário de chave ou consentimento no modal — apenas resumo + navegação.
   - **Não** alterar regra `chatAllowed={hasAiAccess}` derivada de `getStudentAiEligibility()` para “liberar chat” sem homologação 5.8.

3. **Serviço fino de orquestração** (sugestão: `coachByokActivationService.ts`):
   - Mapeamento de erros técnicos → mensagens para aluno no teste de conexão.
   - Chamada de teste via `invokeAiWithPolicy` (único caminho autorizado).
   - **Não** persistir histórico de conversa; **não** logar chave no cliente.

4. **Testes unitários** focados no serviço de ativação/teste (mocks de `invokeAiWithPolicy` / Edge).

5. **Documentação de entrega** opcional: `docs/audits/IA_BYOK_ATIVACAO_GUIADA_IMPLEMENTACAO.md` ao concluir Prompt 2.

### 3.3 O que o Prompt 2 **não inclui**

Ver §8 (fora de escopo). Em especial: Prompt 4 (tutorial longo, vídeo, FAQ extensa), migrations, alteração de Edge (salvo necessidade futura aprovada), homologação Hosted, unificação 054, cobrança academia, Gemini Live.

---

## 4. Fluxo de ativação (definitivo)

```mermaid
flowchart TD
  A[Aluno elegível UX] --> B{FAB ou menu Minha IA}
  B --> C["#/minha-ia — wizard 3 etapas"]
  C --> D{Consentimento RPC 050?}
  D -->|Não| E[Opt-in + termos provisórios K5]
  D -->|Sim| F[Etapa 2: colar chave]
  E --> F
  F --> G["Edge ai-byok-credential upsert (cifra servidor)"]
  G --> H[Etapa 3: Testar conexão]
  H --> I["invokeAiWithPolicy → ai-proxy → Gemini"]
  I -->|OK| J[Estado configurado + CTA Coach se hasAiAccess]
  I -->|Erro| K[Mensagem amigável — sem chave no browser]
  J --> L{Abrir Coach}
  L -->|chatAllowed| M[TrainingCoachAssistant chat]
  L -->|bloqueado| N[Modal política — já autorizado deveria passar]
```

**Ordem obrigatória:** consentimento (se necessário) → cadastro chave no servidor → teste real → (opcional) uso do chat.

**Desativação / substituição:** permanecem nos fluxos atuais da página (revogar chave, opt-out, desativar IA apenas) — **não** remove treinos, histórico IndexedDB nem vínculo academia.

---

## 5. Contrato proposto — teste de conexão real (K1)

### 5.1 Confirmação na política existente (READ-ONLY)

**Conclusão:** `byok_connection_test` e `byok_health_check` podem ser suportados **sem ampliar permissões** no sentido de novo RPC, novo gate ou bypass:

| Camada | Comportamento |
|--------|----------------|
| `invokeAiWithPolicy` | `feature` é `string` livre; política = `assertStudentAiPolicyOrThrow` (perfil cliente + `assert_student_ai_individual_access(true)`). |
| Edge `ai-proxy` | `feature` é **metadado** (log estruturado `ai_proxy_ok`, sem prompt nem chave). Sem whitelist que bloqueie novos valores. |
| Autorização | Mesma cadeia que o chat: JWT titular, RPC 050 com `require_byok`, credencial ativa em `user_ai_credentials`. |
| Rate limit | **Sim** — `consumeAiProxyRateLimit` / `release` por operação `text` (igual chat). Aceito pela decisão K1. |
| Histórico de conversa | **Não** — teste não passa por `assistantService` nem persiste mensagens em IndexedDB. |
| Chave no navegador | **Não** — descriptografia só na Edge após gate. |
| Logs | Edge: log sem prompt; cliente: `redactGeminiSecrets` em falhas. Teste **não** deve logar corpo da requisição com prompt completo em nível `info` no cliente. |

**Nome canônico recomendado:** `feature: 'byok_connection_test'`  
**Alias aceitável** (métricas): `byok_health_check` — usar **um só** no código para evitar duplicidade; documentar no serviço.

### 5.2 Payload sugerido (cliente → `invokeAiWithPolicy`)

```typescript
await invokeAiWithPolicy({
  operation: 'text',
  feature: 'byok_connection_test',
  model: defaultModelFromStatusOrFlash, // ex.: gemini-1.5-flash ou modelo salvo
  prompt: 'Responda com uma única palavra: OK',
  temperature: 0,
});
```

**Critério de sucesso (Prompt 2):** resposta HTTP 200 do proxy com `text` não vazio (conteúdo exato não precisa ser “OK” para o aluno — basta confirmar conectividade).

### 5.3 Mapeamento de erros → estados UX (Etapa 3)

| Estado UX aluno | Origem técnica (exemplos) |
|-----------------|---------------------------|
| Teste em andamento | Promise pendente |
| Conexão validada | `text` recebido sem throw |
| Chave inválida | `BYOK_INVALID_KEY`, `invalid_api_key`, 401/403 Google sanitizado, `AI_PROXY_FAILED` com mensagem de chave |
| Limite de utilização atingido | `AI_RATE_LIMIT`, `AI_CONCURRENT_LIMIT`, 429 |
| Serviço temporariamente indisponível | 503 `rate_limit_unavailable`, falhas de rede, Edge indisponível |
| Erro de configuração | `BYOK_NOT_CONFIGURED`, `CONSENT_REQUIRED`, `STUDENT_PROFILE_REQUIRED` (perfil não autorizado no servidor) |
| Erro não identificado | Demais erros → mensagem genérica + sugestão de tentar de novo / suporte |

**Proibido na UI:** exibir stack trace, JSON bruto, trechos de chave, mensagens `AIza…`.

### 5.4 O que **não** é teste de conexão

- `ai-byok-credential` `action: validate` / validação estrutural no `upsert` **sem** chamada Gemini.
- `validateByokCredentialOnly` no cliente.
- Qualquer `fetch` direto do browser a `generativelanguage.googleapis.com`.

### 5.5 Implementação preferida (Prompt 2)

- Novo método em `byokCredentialService.ts` ou `coachByokActivationService.ts`: `testByokConnectionViaPolicy()` encapsulando `invokeAiWithPolicy` + mapeamento.
- **Sem** alteração de Edge na primeira entrega (decisão K6 + escopo). Se Hosted desatualizado, teste falha com “Erro de configuração” — limitação conhecida.

---

## 6. Limitações conhecidas

| ID | Limitação | Impacto | Ação no Prompt 2 |
|----|-----------|---------|------------------|
| L1 | Hosted pode não ter 030/050/051 + Edges + `AI_CREDENTIALS_ENCRYPTION_KEY` | Opt-in, save e teste falham | Mensagem clara; não consultar Hosted nesta fase |
| L2 | Teste consome **cota de rate limit** BYOK igual a uma mensagem de chat | Usuário pode esgotar limite em testes repetidos | Copy: “cada teste usa sua cota Google/limites do app” |
| L3 | IA-A.5.8 / RPC **054** não integrado ao `assistantService` | Chat não enriquecido com contexto multi-tenant 054 | Não prometer contexto “institucional unificado” na UI |
| L4 | Gemini **Live** retorna 501 `BYOK_LIVE_PENDING` | Voz ao vivo indisponível | Aviso K8 na wizard e FAB |
| L5 | **K4 — Divergência perfil cliente vs SQL 050/051** | FAB ou página podem parecer acessíveis, mas RPC nega | Ver §7; não “corrigir” SQL no Prompt 2 |
| L6 | Ambiente único dev/prod Supabase | Risco operacional em testes | Não usar chaves reais de produção em demos |

---

## 7. K4 — Investigação divergência elegibilidade (documentação)

**Autoridade:** `_student_ai_individual_profile_gate` (migrations **050** / **051**) via `assert_student_ai_individual_access`.

**Regra SQL (resumo):** permite apenas se `tenant_role = 'student'` **ou** `gym_role = 'student'` (e não staff/platform/dev/blocked).

**Regra cliente (`studentAiProfile.ts`, working tree):** adicionalmente permite:

- `role === 'user'` sem `tenant_role` / `gym_role` (B2C); e
- `(academyId || gymId)` com `tenant_role !== 'admin_academy'` **sem** exigir `student` explícito.

**`Layout.tsx`:** `showCoachForStudent` também usa `get_user_company_links` → FAB visível com licença de empresa mesmo que perfil SQL ainda não seja `student`.

### Cenários de divergência

| Cenário | UX cliente | Gate SQL / `getStudentAiEligibility` |
|---------|------------|--------------------------------------|
| B2C `role: user`, roles nulos | Elegível em `AiCredentialsPage` | **NEGA** `STUDENT_PROFILE_REQUIRED` |
| Pós join code: licença ativa, `tenant_role`/`gym_role` ainda não `student` | FAB via company links + possível elegível no cliente | **NEGA** até perfil atualizado |
| Aluno com `tenant_role: student` | Alinhado | **Permite** (se consent + BYOK) |

### Proposta separada (fora Prompt 2 — decisão humana futura)

**Opção A (dados):** após `redeem_company_join_code`, garantir persistência de `tenant_role`/`gym_role` = `student` no `users` + refresh `UserContext`.

**Opção B (política):** migration futura alinhando SQL ao critério B2C/join ampliado do cliente (exige staging e revisão RLS).

**Opção C (UX conservadora):** restringir `isEligibleStudentForIndividualAi` ao espelho estrito SQL (FAB some para casos ambíguos) — **não** adotar no Prompt 2 sem decisão, pois conflita com preservação integral das alterações locais solicitadas.

**Prompt 2:** tratar mensagem `STUDENT_PROFILE_REQUIRED` na wizard com texto orientativo (“perfil ainda em sincronização; tente sair e entrar ou fale com a academia”) e **registrar** pendência em relatório de implementação.

---

## 8. Expressamente fora de escopo (Prompt 2)

- Migrations novas ou edição de **050, 051, 054** e gates SQL.
- Deploy ou alteração de **Edge Functions** (`ai-proxy`, `ai-byok-credential`) — salvo correção bloqueante aprovada em fase posterior.
- Consultas / alterações **Hosted** Supabase.
- Cobrança institucional, `novoAiAccessService` no fluxo BYOK, débito academia.
- Segundo AI Gateway, SDK Gemini no browser, armazenamento local da chave pós-save.
- Unificação `TrainingCoachAssistant` / `assistantService` com `completeAI` + **RPC 054** (IA-A.5.8).
- Liberar chat por **nova regra de UI** que ignore `getStudentAiEligibility()` ou pendência 5.8.
- Gemini Live / relay WebSocket.
- Prompt 4: tutorial completo com screenshots, roteiro de vídeo gravado, FAQ extensa (pode haver links placeholder).
- Commit, push, deploy.

---

## 9. Arquivos previstos (Prompt 2)

### 9.1 Criar

| Arquivo | Função |
|---------|--------|
| `components/coach/CoachByokActivationWizard.tsx` | UI 3 etapas + estados pós-ativação |
| `services/coachByokActivationService.ts` | Teste via policy + mapa erros UX |
| `services/__tests__/coachByokActivationService.test.ts` | Testes unitários |
| `docs/audits/IA_BYOK_ATIVACAO_GUIADA_IMPLEMENTACAO.md` | Relatório de entrega (opcional) |

### 9.2 Modificar

| Arquivo | Mudança planejada |
|---------|-------------------|
| `pages/AiCredentialsPage.tsx` | Integrar wizard, título “Ativar meu Coach Virtual”, textos K5/K8 |
| `components/StudentAiPolicyPrompt.tsx` | CTA “Ativar meu Coach Virtual” → mesma rota (query/âncora opcional) |
| `components/chatbot/TrainingCoachAssistant.tsx` | Modal: orientação + link único para ativação (**sem** duplicar forms) |
| `services/byokCredentialService.ts` | Opcional: delegar teste ao `coachByokActivationService` |
| `services/studentAiPolicyErrors.ts` | Mensagens amigáveis auxiliares para teste (se necessário) |

### 9.3 Preservar (não reverter)

| Arquivo | Observação |
|---------|------------|
| `components/layout/Layout.tsx` | `showCoachForStudent`, `hasAiAccess`, `chatAllowed`, company links |
| `services/studentAiProfile.ts` | `isCoachUiVisible` / elegibilidade ampliada |
| `services/__tests__/studentAiA26Regression.test.ts` | Regressões FAB/perfil |

### 9.4 Não modificar (Prompt 2)

`supabase/migrations/*`, `supabase/functions/*`, `novoAiAccessService`, piloto `GeminiBYOKProvider` / 054, `assistantService` (além de imports indiretos já existentes).

---

## 10. Critérios de aceitação (Prompt 2)

1. Aluno **não técnico** entende na página o que é o Coach, que é opcional e que precisa de chave Google própria.
2. Link oficial https://aistudio.google.com/apikey presente na Etapa 1.
3. Etapa 2 usa **somente** `validateAndSaveByokCredential` / consent RPC existentes; chave mascarada; substituição e cancelar funcionam.
4. Etapa 3 executa **teste real** via `invokeAiWithPolicy` + `ai-proxy`; estados UX da §5.3 implementados.
5. Após sucesso, UI mostra configurado; **“Ir para o Coach”** só aparece ou só navega ao chat se `getStudentAiEligibility().allowed === true`.
6. FAB sem BYOK abre modal com orientação e **um** caminho para `/minha-ia` ou `/configuracoes/ia` — **sem** segundo formulário de chave.
7. Desativar/revogar **não** bloqueia treinos.
8. Aviso explícito: voz Live indisponível no BYOK.
9. Textos K5 presentes (provisórios, sem alegação jurídica definitiva).
10. `npm test` nas suítes novas/afetadas em `services/__tests__/`; `npm run build` se houver mudança estrutural relevante.
11. Nenhum novo armazenamento de chave no cliente; nenhuma chamada browser→Google direta para inferência.

---

## 11. Plano de testes (resumo)

| Tipo | Casos |
|------|--------|
| Unitário | Mapeamento erro → mensagem; sucesso mock `invokeAiWithPolicy`; chave vazia na Etapa 2 (UI) |
| Manual local | Opt-in → save → teste OK; chave inválida (Google); rate limit; revoke → teste falha `BYOK_NOT_CONFIGURED`; FAB → mesma página |
| Regressão | `studentAiPolicy.test.ts`, `studentAiA26Regression.test.ts`, `byokRedact.test.ts` |
| Não executar no Prompt 2 | Isolamento multi-tenant formal (Prompt 3), Hosted verification (K6) |

---

## 12. Textos informativos provisórios (K5 — esboço para implementação)

Blocos mínimos a inserir na wizard (revisão jurídica futura):

- Você utiliza **sua própria** chave de API Google; o FitCoach **não** fornece nem paga por esse consumo.
- O Google pode aplicar **limites, políticas e cobranças** conforme sua conta.
- A chave é **credencial privada**; guarde-a como senha; a academia e o personal **não** devem visualizá-la neste fluxo.
- Ativar o Coach é **opcional**; treinos e histórico continuam disponíveis sem IA.
- Você pode **desativar** ou **substituir** a chave a qualquer momento nesta página.
- **Voz ao vivo** com Gemini não está disponível no modo BYOK nesta versão.

Consentimento: continuar usando RPC `set_student_ai_individual_consent` + versão `fitcoach-ia-individual-byok-v1`.

---

## 13. Recomendação e próximo passo

| Item | Veredito |
|------|----------|
| Viabilidade técnica | **CONFIRMADA** com decisões K1–K8 |
| Prompt 2 | **Pronto para iniciar** após **autorização humana explícita** neste chat ou ticket |
| Bloqueio conhecido | Divergência K4 pode impedir opt-in/teste para subset de alunos até proposta A/B/C |
| Auditoria segurança Prompt 1 | **Mantida válida** enquanto não houver mudança em Edge/migrations de credenciais |

**Aguardando:** comando explícito do responsável para executar **Prompt 2 — implementação local**.

---

## Referências de código (evidência K1 / K4)

- Política cliente: `services/invokeAiWithPolicy.ts` (`assertStudentAiPolicyOrThrow`, `feature` livre).
- Proxy: `supabase/functions/ai-proxy/index.ts` (gate 050, rate limit, log sem prompt).
- Gate SQL: `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql` (`_student_ai_individual_profile_gate`).
- Perfil cliente: `services/studentAiProfile.ts`.
- FAB: `components/layout/Layout.tsx` (`hasAiAccess`, `chatAllowed`).

---

**FIM — Decisões Prompt 2 — somente planejamento.**