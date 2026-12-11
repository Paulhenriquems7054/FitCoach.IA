# FASE 051-B.1 — Adaptadores de autorização ao snapshot central

**Projeto:** FitCoach.IA  
**Data:** 2025-12-05  
**Referências:** `FASE_050_AUDITORIA_POS_049.md`, `FASE_051_A_PLANO_TECNICO.md`, Fases 049-B/E  

---

## 1. Resumo executivo

`usePlatformAuthorization` e `useAuthorizationFlags` passaram a **ler exclusivamente** o `AuthorizationProvider` / `refreshAuthorizationSnapshot`, sem disparar `refreshPlatformAuthorization` nos hooks. A derivação de flags é **fail-closed** e baseada no contexto RPC já embutido no snapshot (`snapshot.platform.context` + `snapshot.normalized`).

O cache legado `platformAuthorizationService` é **espelhado** via `seedPlatformAuthorizationCache` após cada snapshot resolvido, para manter `developerUtils` e combinações `platformKnown && isPlatformDeveloperUser(user)` sem segunda RPC nesta fase.

---

## 2. Inventário de consumidores

| Hook | Consumidor | Campos utilizados | Finalidade | Compatibilidade necessária |
|------|------------|-------------------|------------|----------------------------|
| `useAuthorizationFlags` | `AdminDashboardPage` | `loading`, `isPlatformDeveloper`, `canManageGym`, `canPlatformOperations`, `isPlatformSuperAdmin` | UI admin / links gestão | Estados loading; flags RPC |
| `useAuthorizationFlags` | `PlatformProvisionCompanyPage` | `loading`, `platformKnown`, `isPlatformSuperAdmin`, `reload` | Gate provisionamento | Fail-closed até `platformKnown` |
| `useAuthorizationFlags` | `StudentManagementPage` | `canPlatformOperations` | Bypass “admin plataforma” em operações | Não expandir privilégio |
| `useAuthorizationFlags` | `PermissionsManagementPage` | `canManageGym` | Entrada UI permissões | Igual semântica RPC |
| `useAuthorizationFlags` | `ProfilePage` | `canManageGym`, `isPlatformSuperAdmin` | Seções administrativas no perfil | — |
| `useAuthorizationFlags` | `SettingsPage` | `canManageGym` | Opções admin | — |
| `usePlatformAuthorization` | `usePermissions` | `context`, `platformKnown`, `isPlatformSuperAdmin`, `isGymAdmin`, `loading` | Papel staff + IndexedDB UX | Contexto RPC do snapshot |
| `usePlatformAuthorization` | `usePremiumAccess` | `loading`, `platformKnown` + `developerUtils` | Premium/dev | Cache espelhado |
| `usePlatformAuthorization` | `useSubscription` | idem | Assinatura/dev | idem |
| `usePlatformAuthorization` | `ProtectedFeature` | idem | Feature flag dev | idem |
| `usePlatformAuthorization` | `AiAccessGate` | idem | Gate IA | idem |
| `useAuthorizationFlags` | (indireto) via `usePlatformAuthorization` | API pública preservada | — | — |

**Autorização vs apresentação:** todos os campos acima influenciam **gates ou ações de UI**; nenhum consumidor nesta lista usa apenas tema/layout.

**Assíncrono / erro:** consumidores checam `loading` e/ou `platformKnown`; adaptador preserva isso.

---

## 3. Arquitetura anterior

```
usePlatformAuthorization → useEffect → refreshPlatformAuthorization()
  → RPC get_platform_authorization_context (cache platformAuthorizationService)
useAuthorizationFlags → usePlatformAuthorization (derivação local)
AuthorizationProvider → useAuthorizationSnapshot → refreshAuthorizationSnapshot()
  → mesma RPC (cache authorizationService)
```

Duas cargas RPC paralelas por sessão (F050-01).

---

## 4. Arquitetura após adaptação

```
AuthorizationProvider → refreshAuthorizationSnapshot() [única carga na UI central]
  → snapshot.platform.context
usePlatformAuthorization → useAuthorizationOptional() → authorizationLegacyAdapter
  → seedPlatformAuthorizationCache (espelho, sem RPC)
useAuthorizationFlags → usePlatformAuthorization + deriveLegacyAuthorizationFlags
developerUtils → getCachedPlatformAuthorization (preenchido pelo espelho)
```

---

## 5. Arquivos

### Criados

- `hooks/authorizationLegacyAdapter.ts`
- `services/__tests__/authorizationLegacyAdapter051B1.test.ts`
- `docs/audits/FASE_051_B1_ADAPTADORES_AUTORIZACAO.md`

### Modificados

- `hooks/usePlatformAuthorization.ts`
- `hooks/useAuthorizationFlags.ts`
- `services/platformAuthorizationService.ts` (`seedPlatformAuthorizationCache`)

### Removidos

- Nenhum

---

## 6. Contratos públicos preservados

### `usePlatformAuthorization`

Preservados: `loading`, `ready`, `platformKnown`, `context`, `isPlatformSuperAdmin`, `isPlatformDeveloper`, `isGymAdmin`, `reload`.

**Adicionados (não quebram consumidores):** `canAccessPlatformMaster`, `canAccessPlatformTechnical` — alinhados a `snapshot.normalized` + revalidação booleana RPC (mesmo padrão que `homeResolver`).

### `useAuthorizationFlags`

Preservados: `loading`, `ready`, `platformKnown`, `context`, `reload`, `isPlatformDeveloper`, `isPlatformSuperAdmin`, `isGymAdmin`, `canPlatformOperations`, `canManageGym`.

---

## 7. Propriedades incompatíveis / nuances

| Tópico | Tratamento |
|--------|------------|
| `canAccessPlatformMaster` / `Technical` no hook legado | Exigem `normalized` **e** flag RPC (`isPlatformSuperAdmin` / `isPlatformDeveloper`); dependem do **hat ativo** via `computeNormalizedFlags`. Consumidores antigos não usavam esses nomes no hook — documentado para B.3/B.5. |
| `isGymAdmin` | RPC `gym_role` **ou** membership admin ativa (`activeCompanyId` / qualquer membership owner/admin); super admin global não vira `isGymAdmin` salvo `gym_role === 'admin'`. |
| Fora de `AuthorizationProvider` | Fail-closed (`platformKnown: false`); não há RPC de fallback no hook (evita segunda fonte). |

---

## 8. Falhas e fail-closed

- `lifecycle` resolving / loading → sem flags privilegiadas.
- `platform.rpcOk === false` ou `context.ok !== true` → `platformKnown: false`.
- Erro RPC no snapshot → mesmo comportamento.
- Logout / `unauthenticated` → `clearPlatformAuthorizationCache`.
- **Não** se usa localStorage, IndexedDB ou `user.gymRole` isolado nos adaptadores.

---

## 9. Testes executados

| Suíte | Resultado |
|-------|-----------|
| `authorizationLegacyAdapter051B1.test.ts` | **8/8** (novo) |
| `authorizationSnapshot.test.ts` | Pass |
| `platformAuthorization.test.ts` | Pass |
| `homeResolver.test.ts` | Pass |
| `authIntegration049E.test.ts` | Pass |
| `routeAccessMatrix.test.ts` | Pass |
| **Suítes 049 específicas** | **75/75** (inalteradas + 8 novos fora do grupo 049) |
| `npm test` completo | **211 pass**, **20 fail**, **231 total** |

### Comparação com baseline Fase 050

| Métrica | F050 | Pós B.1 |
|---------|------|---------|
| Aprovados | 203 | **211** (+8 testes B.1) |
| Falhas | 20 | **20** (inalterado) |
| Regressão promocional | 1 | 1 (`promotionalRemoved` — escopo B.6) |
| `React.act` | 19 | 19 (escopo B.7) |

`npm run build`: **OK**

---

## 10. RPC duplicadas (pendência B.2)

| Chamada | Onde ainda existe | Status pós B.1 |
|---------|-------------------|----------------|
| `get_platform_authorization_context` via `refreshAuthorizationSnapshot` | `AuthorizationProvider` | **Ativa (fonte)** |
| `refreshPlatformAuthorization` | Serviços/import dinâmicos (`companyStudentService`, `gymApiKeyService`, testes, etc.) | **Não removida**; hooks **não** invocam |
| Cache legado | `platformAuthorizationService` | Preenchido por **espelho** do snapshot |

**Achado:** hooks deixaram de duplicar RPC na montagem; chamadas diretas ao serviço legado em outros módulos permanecem para B.2.

---

## 11. Pendências B.2+

- Unificar invalidação: `clearPlatformAuthorizationCache` + `clearAuthorizationSnapshotCache` em todos os fluxos.
- Migrar `developerUtils` para ler snapshot diretamente e depreciar espelho.
- Eliminar `refreshPlatformAuthorization` em caminhos quentes quando consumidores estiverem no snapshot.
- B.3: gates de páginas admin.
- B.5/B.6/B.7: conforme plano 051-A.

---

## 12. Riscos residuais

- **Hosted:** RLS/RPC não validados nesta fase.
- **Race espelho cache:** se código chamar `refreshPlatformAuthorization` em paralelo ao provider, cache legado pode divergir brevemente até próximo snapshot.
- **Hat vs flag global:** `canManageGym` no snapshot normalizado varia com hat; flags legadas `canManageGym` nos adaptadores permanecem **independentes do hat** (RPC gym/membership), compatível com consumidores atuais.

---

## 13. Declaração de segurança

- Nenhuma alteração no Supabase Hosted, SQL, migrations ou Edge Functions.
- Nenhum commit, push ou deploy.
- Privilégios nos adaptadores **não** derivam de storage local nem de perfil cliente isolado.
- Validação efetiva de operações sensíveis continua no backend.

---

## 14. Declaração final obrigatória

1. **Arquivos analisados:** hooks, `AuthorizationContext`, `authorizationService`, consumidores listados §2, docs 050/051-A.  
2. **Arquivos criados:** §5.  
3. **Arquivos modificados:** §5.  
4. **Código fora do escopo:** não.  
5. **Testes:** criados B.1; não alterada config Jest/RTL.  
6. **Configuração:** não alterada.  
7. **Migrations / SQL / Hosted / deploy / commit / push:** não.  
8. **Build:** sucesso.  
9. **Pendências B.2:** consolidação RPC/cache legado e `developerUtils`.  

**Fase 051-B.1 concluída. Aguardar autorização para 051-B.2.**