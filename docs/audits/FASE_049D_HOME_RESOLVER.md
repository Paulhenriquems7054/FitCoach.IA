# FASE 049-D — `homeResolver`

**Status:** Concluída (repo local)  
**Integração `App.tsx` / Sidebar:** Fase **049-E** (não iniciada)  
**Hosted / SQL / deploy / commit:** intocados

---

## Arquivos

| Ação | Caminho |
|------|---------|
| Criado | `auth/homeResolverTypes.ts` |
| Criado | `auth/homeResolver.ts` |
| Criado | `services/__tests__/homeResolver.test.ts` |
| Criado | `docs/audits/FASE_049D_HOME_RESOLVER.md` |
| Modificado | `auth/index.ts` |
| Modificado | `docs/audits/FASE_049_IMPLEMENTACAO_AUTORIZACAO_NAVEGACAO.md` |

---

## Arquitetura

Função pura **`resolveHomeDestination(input)`** em `auth/homeResolver.ts`:

1. **Sessão** — `none` / `unauthenticated` → `/login`; `local_demo` → `/home` (`demo_isolated`).
2. **Integridade RPC** — falha/timeout → staff `authorization_unavailable` + `/home`; aluno → `/home` com `limitedMode` (DEC-049-03).
3. **Hat inválido ou ausente** — `hat_selection_required` ou `no_authorized_context`.
4. **Autorização efetiva** — mapeamento hat → path só com flags + confirmação RPC (`isPlatformSuperAdmin` / `isPlatformDeveloper` / `canManageGym` etc.).
5. **Defesa** — destinos administrativos validados com `evaluateRouteAccess` (não substitui guards nas páginas).
6. **Comercial** (`HomeResolverCommercialHint`) — **ignorado** na decisão (DEC-049-02).

`HomeResolverCommercialHint` existe apenas para testes e futura telemetria; assinatura paga **não** redireciona para `AdminDashboardPage`.

---

## Tabela cenário → destino

| Cenário | Hat / sessão | Status | Path |
|---------|----------------|--------|------|
| Super Admin | `platform_master` + flag + RPC | `resolved` | `/platform-provision-company` |
| Super + dev (preferência master) | `platform_master` | `resolved` | `/platform-provision-company` |
| Super + dev (preferência técnico) | `platform_technical` | `resolved` | `/admin-dashboard` |
| Técnico sem super | `platform_technical` | `resolved` | `/admin-dashboard` |
| Admin academia | `gym_admin` + `canManageGym` | `resolved` | `/gym-admin` |
| Personal | `personal` | `resolved` | `/professional` |
| Professor | `gym_trainer` | `resolved` | `/trainer-workout` |
| Recepção | `gym_receptionist` | `resolved` | `/student-management` |
| Aluno academia / B2C | `student_*` | `resolved` | `/home` |
| B2C pago | `student_b2c` + commercial hint | `resolved` | `/home` (não admin) |
| Não autenticado | `unauthenticated` | `redirect_login` | `/login` |
| dev123 / demo | `local_demo` | `demo_isolated` | `/home` |
| RPC down (staff) | staff hat | `authorization_unavailable` | `/home` |
| RPC down (aluno) | student | `resolved` | `/home` (`limitedMode`) |
| Timeout | qualquer staff | `authorization_unavailable` | `/home` |
| Hat inválido | `hatInvalid` | `hat_selection_required` | `/home` |
| Sem contexto | hats vazios | `no_authorized_context` | `/home` |

---

## Testes

```text
npm test -- services/__tests__/homeResolver.test.ts services/__tests__/routeAccessMatrix.test.ts services/__tests__/authorizationSnapshot.test.ts
```

```text
npm test -- services/__tests__/homeResolver.test.ts services/__tests__/routeAccessMatrix.test.ts services/__tests__/authorizationSnapshot.test.ts
```

```
Test Suites: 3 passed, 3 total
Tests:       50 passed, 50 total
```

(`homeResolver.test.ts`: 23 | `routeAccessMatrix.test.ts`: 17 | `authorizationSnapshot.test.ts`: 10)

---

## Limitações

- **Produção inalterada** — `App.tsx` ainda usa lógica legada (incl. B2C→admin até 049-E).
- Resolver não aplica modal de troca de hat (só `suggestHatSwitch`).
- `no_authorized_context` usa `/home` como hub seguro; onboarding (`/claim-academy`) pode ser refinado na 049-E.
- `tsc --noEmit` global continua com dívida histórica.

---

*Sem SQL Hosted, migrations, deploy ou commit.*