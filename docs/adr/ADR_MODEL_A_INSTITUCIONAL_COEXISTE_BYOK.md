# ADR — Modelo A: IA institucional coexistindo com BYOK

| Campo | Valor |
|-------|--------|
| **ID** | ADR-MODEL-A-001 |
| **Status** | Aceito (Fase 0 — documentação) |
| **Data** | 2026-12-22 |
| **Relacionado** | ADR-IA-COACH-001, `docs/MODEL_A_FASE_0_CONTRATO_COMERCIAL_E_FUNCIONAL.md` |

## Contexto

FitCoach.IA hoje roteia chamadas Gemini de alunos via **BYOK** (`ai-proxy` + `user_ai_credentials`). Paralelamente existem RPCs de **cota por academia** (`verificar_limite_antes_uso`, `academy_consume_usage`) não acopladas ao Coach.

O **Modelo A** faz o FitCoach pagar a API para alunos de academias B2B com Coach incluído, sem cadastro de chave individual.

## Decisão

1. Introduzir modo explícito `institutional` distinto de `byok` e `local`, sem fallback automático entre eles.
2. Credencial Gemini da plataforma **somente** em secrets da Edge (nunca `VITE_*`).
3. BYOK permanece para B2C e demais fluxos já homologados; nenhum débito institucional em chamadas BYOK.
4. Autorização de tenant e consumo **no servidor**; cliente usa fachada de consulta (Fase 1) e depois Edge com `billing_mode`.
5. Entitlement comercial `coach_virtual_included` não será inferido de colunas `limite_*` em `companies`.
6. Liberação operacional Master (055–059) permanece pré-requisito de uso institucional.

## Consequências

- Novo provider `platform_cloud` (fase posterior) e extensão de `ai-proxy`.
- Ledger de tokens/custo e orçamento agregado academia/plataforma (migrations futuras, fora Fase 0–1).
- Homologação `resolve_coach_context` (054) obrigatória antes de multi-academia em produção.

## Alternativas rejeitadas

- Reutilizar BYOK do aluno com reembolso FitCoach — viola produto e compliance.
- Chave plataforma no frontend — rejeitado por segurança (Fase 047.1).
- Inferir entitlement só por `limite_texto > 0` — rejeitado por marketing/legado.