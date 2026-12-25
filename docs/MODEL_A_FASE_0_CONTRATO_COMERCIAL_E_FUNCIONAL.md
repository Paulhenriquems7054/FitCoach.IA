# Modelo A — Fase 0: contrato comercial e funcional

**Data:** 22/12/2026  
**Status:** documentação aprovada nesta fase (sem alteração Hosted/código de autorização definitiva).  
**Projeto Supabase único:** `dbugchiwqwnrnnnsszel` — toda operação remota = produção.

---

## 1. Decisões comerciais registradas

| Decisão | Valor | Regra |
|---------|-------|--------|
| Inclusão do Coach | `all` | Coach Virtual incluído em todos os planos B2B de academias |
| Alunos autorizados | `all` | Todos os elegíveis com vínculo + licença ativa |
| Ao atingir limite | `renew` | Bloqueio até o próximo período; sem cobrança automática de excedente |

### 1.1 Interpretação obrigatória

1. Não há plano B2B que exija adicional separado só para o Coach.
2. Inclusão comercial ≠ uso ilimitado; cotas e limites operacionais por plano.
3. Sem lista manual de alunos beneficiados.
4. Staff (professor, recepção, admin academia, personal) **fora** da 1ª liberação institucional textual.
5. FitCoach.IA paga Gemini via credencial **somente no servidor**.
6. BYOK B2C e fluxos já existentes **permanecem**; sem mistura de faturamento institucional.
7. Pagamento confirmado **não** libera academia automaticamente — gate operacional Master (058–059) preservado.
8. 1ª liberação institucional: **texto**, **online**, **alunos de academia elegíveis** apenas.

---

## 2. Matriz de elegibilidade (Coach institucional)

| Perfil / situação | Coach institucional |
|-------------------|---------------------|
| Aluno com licença ativa em academia elegível | Permitido (dentro das cotas), após gates servidor |
| Aluno sem licença ativa | Negado |
| Vínculo expirado/suspenso | Negado |
| Aluno em duas academias | Tenant resolvido e validado no **servidor** (054 homologação pendente) |
| Professor / recepção / admin academia | Fora do escopo v1 |
| Personal trainer | Fora do escopo v1 |
| B2C | Fluxo individual / BYOK existente |
| Academia sem assinatura ativa ou sem liberação operacional | Negado |
| Limite institucional esgotado | Negado até renovação |

---

## 3. Entitlements (`coach_virtual_included`)

- Direito explícito de produto: **`coach_virtual_included = true`** em todos os planos B2B academia.
- **Não** inferir entitlement de `companies.limite_texto|imagem|voz`.
- **Não** confundir assinatura paga com liberação operacional.
- Representação final (coluna, catálogo `subscription_plans` / `app_plans`) — **decisão pós-inspeção do Hosted**; Fase 0 **não** cria migration.

---

## 4. Três controles de orçamento

| Nível | Objetivo | Estado no código (auditoria 22/12/2026) |
|-------|----------|----------------------------------------|
| **A. Individual** | Teto por aluno no período | `company_monthly_usage` + `verificar_limite_antes_uso` (unidades texto/imagem/voz) |
| **B. Agregado academia** | Teto custo FitCoach por `company_id` | **Não comprovado** — requer desenho + atomicidade |
| **C. Global plataforma** | Teto FitCoach total | Legado `ai_monthly_usage.hard_limit_usd` sem enforcement no Edge |

**Bloqueadores financeiros (valores numéricos):** cota/aluno, orçamento/academia, teto global, modelos Gemini, política de tokens, margem — **aprovação formal pendente** antes da fase de consumo/reserva.

---

## 5. Período de consumo (contrato alvo)

- **Proposta:** mês civil alinhado às RPCs (`TO_CHAR(NOW(), 'YYYY-MM')` em `academy_consume_usage`).
- **Fuso:** definir como `America/Sao_Paulo` na implementação futura (hoje RPCs usam `NOW()` do Postgres).
- Renovação, mudança de plano, suspensão, chamadas “na virada” e idempotência de reset — **servidor é fonte da data de renovação** exibida na UI.
- Fase 0: **confirmar** compatibilidade com assinatura Cakto/Stripe em fase de billing.

---

## 6. Contrato técnico futuro (reserva / liquidação)

1. `request_id` idempotente  
2. Validar identidade, licença, empresa, entitlement, período  
3. Reserva atômica (individual + academia + plataforma)  
4. Chamada Gemini (credencial plataforma)  
5. Tokens in/out da resposta  
6. Liquidação ou liberação em falha elegível  
7. Sem débito duplicado em retry  
8. Log auditável  

Unidades (`texto`/`imagem`/`voz`) e tokens/custo **coexistem**; não se substituem.

---

## 7. Coexistência de modos

| Modo | Pagador | Credencial |
|------|---------|------------|
| `institutional` | FitCoach.IA | Secret Edge (futuro) |
| `byok` | Usuário | `user_ai_credentials` |
| `local` | Infra local | Ollama — **opt-in explícito** |

Sem fallback silencioso entre modos.

---

## 8. Contrato UI ↔ autorização ↔ Edge (Fase 1+)

- **Fase 1:** `checkAiBeforeSend` — somente leitura; `canSend` institucional **sempre false**.
- **Fase 2+:** Edge `billing_mode=institutional`; autoridade no Postgres; cliente **não** envia `company_id` como prova de tenant.

Ver implementação: `services/modelA/checkAiBeforeSend.ts`.

---

## 9. Riscos e dependências

| Risco | Mitigação futura |
|-------|------------------|
| Homologação RPC 054 inconclusiva | Não liberar institucional multi-tenant até H7/H8 |
| Chat só BYOK hoje | Provider `platform_cloud` + Edge |
| Hosted = produção | Runbook + backup antes de SQL |
| Sem ledger de tokens | Migration + pós-processamento Gemini |
| Drift repo vs Hosted | Pacote READ-ONLY antes de apply |

---

## 10. Critérios de aceite Fase 0

- [x] Decisões `all` / `all` / `renew` registradas  
- [x] Planos B2B cobertos pela regra comercial  
- [x] Elegibilidade por licença + vínculo  
- [x] Staff/personal fora do escopo v1  
- [x] BYOK B2C preservado  
- [x] Bloqueio até renovação documentado  
- [x] Três níveis de orçamento especificados  
- [ ] Valores numéricos de cotas — **bloqueador formal** (pendente negócio)  
- [x] Contrato reserva/liquidação documentado  
- [x] Sem alteração Hosted/migration/código de produção institucional nesta entrega de documento  

ADR complementar: `docs/adr/ADR_MODEL_A_INSTITUCIONAL_COEXISTE_BYOK.md`.