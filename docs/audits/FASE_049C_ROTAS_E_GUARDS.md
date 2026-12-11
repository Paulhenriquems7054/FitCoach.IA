# FASE 049-C — Matriz de rotas e guards

**Status:** Concluída (repositório local). **Não** integrada ao `App.tsx` / Sidebar (049-E).

## Fonte única

| Artefato | Caminho |
|----------|---------|
| Matriz de rotas | `routes/routeConfig.ts` |
| Avaliação de acesso | `routes/evaluateRouteAccess.ts` |
| Guards React | `components/guards/*` |
| Snapshot | `auth/authorizationService.ts` |

## Políticas × hats (resumo)

| Política | Flags principais | Hats típicos |
|----------|------------------|--------------|
| `public` | — | qualquer |
| `authenticated_supabase` | sessão Supabase | todos autenticados |
| `student_area` | `canAccessStudentArea` | student_* |
| `personal_area` | `canAccessPersonalArea` | personal |
| `trainer_tools` | `canAccessTrainerTools` | gym_trainer, personal, admin |
| `gym_staff` | `canAccessGymStaff` | staff (deny student_*) |
| `gym_admin` | `canManageGym` | gym_admin, platform_master |
| `platform_technical` | `canAccessSensitiveRoutes` | technical, master, gym_admin |
| `platform_master` | `canAccessPlatformMaster` + revalidação RPC super admin | platform_master |
| `demo_seed_only` | `canAccessPlatformTechnical` + env | platform_technical |

Rotas com `denyHats` bloqueiam alunos em painéis administrativos mesmo com URL direta.

## Guards

| Componente | Uso |
|------------|-----|
| `PermissionGuard` | path → matriz |
| `PlatformGuard` | mode `master` \| `technical` |
| `GymGuard` | scope `admin` \| `staff` |
| `TrainerGuard` | `/trainer-workout` |
| `StudentGuard` | `/student-ai-plans` |
| `AuthenticatedGuard` | delega à matriz |

Estados de fallback: loading, denied, unauthenticated, authorization_unavailable, session_local_demo, unknown_route.

## Segurança 049-C

- `platform_master` exige `isPlatformSuperAdmin` no RPC em `computeNormalizedFlags`.
- Timeout RPC 10s → `AUTHORIZATION_TIMEOUT` fail-closed.
- Hat em localStorage validada contra enum; sem elevação de privilégio.
- Contratos 017/025 isolados (sem mudança na 049-C além do consumo existente).

## Adoção

Envolver páginas com guards **na 049-E**. Enquanto isso, `App.tsx` permanece com lógica legada.