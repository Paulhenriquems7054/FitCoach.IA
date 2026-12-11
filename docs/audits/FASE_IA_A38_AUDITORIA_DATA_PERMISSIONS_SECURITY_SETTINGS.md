# FASE IA-A.3.8 — Auditoria READ-ONLY: `users.data_permissions` e `users.security_settings`

**Data:** 2025-12-09 (UTC-3)  
**Projeto:** `D:\FitCoach.IA-main`  
**Project Ref (Hosted):** `dbugchiwqwnrnnnsszel` (referência de fases IA-A.3.5–3.7; **nenhum SQL executado nesta fase**)  
**Modo:** READ-ONLY (somente leitura do repositório e cruzamento com relatórios IA-A.3.6 / IA-A.3.7)  
**Artefato criado:** este relatório apenas — **sem** alteração de código funcional, migrations ou Hosted.

---

## 1. Resumo executivo

Os campos `public.users.data_permissions` e `public.users.security_settings` são **JSONB de preferências de privacidade/UX** (consentimento de armazenamento local de peso, treino e chat; flags de notificação/biometria). **Não** alimentam `usePermissions`, `permissionsService` de papéis de academia, `platform_admin_roles`, `gym_role`, billing nem gates de rota administrativa.

| Conclusão | Detalhe |
|-----------|---------|
| **Uso real no app** | Quase exclusivamente **Privacidade** (`PrivacyPage`) + persistência de perfil (`UserContext` → IndexedDB; nuvem via `saveUserToSupabase` / RPC `update_own_profile` quando outros fluxos salvam perfil). |
| **Autorização efetiva** | Papéis e páginas: **snapshot RPC** (`get_platform_authorization_context`), membership empresa e **permissoes de role** em IndexedDB (`gym_role_permissions`) — **independentes** destes JSONB. |
| **Backend** | Migration **017**: `update_own_profile` aceita substituição **integral** dos JSONB sem validação de schema; trigger `protect_users_billing_columns` **não** lista `data_permissions` / `security_settings` como colunas protegidas (apenas impede mistura de campos de privilégio/billing no mesmo `profile_update`). |
| **Risco de elevação de privilégio** | **Não evidenciado** no código TypeScript atual via estes campos. Riscos remanescentes: **integridade/privacidade** (JSON arbitrário, dessincronia cliente–nuvem, futuro uso staff sem validação servidor). |
| **Hosted IA-A.3.7** | `update_own_profile` classificado **P2** (R37-09); definição byte-a-byte depende de **A37-02** (não anexada nesta fase). Corpo **esperado** = **017** no repositório. |

---

## 2. Escopo e método

- Busca textual por `data_permissions`, `security_settings`, `dataPermissions`, `securitySettings` e chaves conhecidas (`allowWeightHistory`, `biometricEnabled`, etc.).
- Leitura de `permissionsService`, `usePermissions`, `supabaseService`, `PrivacyPage`, migration **017**, `schema.sql` e docs de auditoria **A36/A37**.
- **Não** executado: SQL no Hosted, migrations, commits, alteração de código.

---

## 3. Semântica dos campos (repositório)

### 3.1 `data_permissions`

| Fonte | Conteúdo documentado |
|-------|----------------------|
| `supabase/schema.sql` (default JSONB) | `allowWeightHistory`, `allowMealPlans`, `allowPhotoAnalysis`, `allowWorkoutData`, `allowChatHistory` |
| `types.ts` | Três flags ativas + duas **legadas** (`allowMealPlans`, `allowPhotoAnalysis`) marcadas como ignoradas pós FASE 031 |
| `permissionsService.normalizeDataPermissions` | **Allowlist de leitura no cliente:** só `allowWeightHistory`, `allowWorkoutData`, `allowChatHistory` (default `true`) |

### 3.2 `security_settings`

| Fonte | Conteúdo |
|-------|----------|
| `schema.sql` / defaults em código | `biometricEnabled` (default `false`), `securityNotifications` (default `true`) |
| `types.ts` | + opcional `lastPasswordChange` |
| Consumo no app | `securityNotifications` apenas na UI de `PrivacyPage`; `biometricEnabled` **sem leitores** em serviços TypeScript |

**Distinção importante:** o nome `data_permissions` **não** é o mesmo conceito que `RolePermissions` / `usePermissions` (capacidades de treinador/recepcionista/admin).

---

## 4. Inventário de referências

### 4.1 Código funcional (runtime)

| Arquivo | Linha(s) aprox. | Papel | Origem do valor | Quem altera | Decisão de autorização? |
|---------|-----------------|-------|-----------------|-------------|-------------------------|
| `types.ts` | 114–127 | Tipos `User.dataPermissions` / `securitySettings` | Schema / perfil carregado | — | Não |
| `context/UserContext.tsx` | 42–50 | Defaults no `initialUser` | Hardcoded | Usuário via `setUser` | Não |
| `context/UserContext.tsx` | 207–239 | `useEffect` → `saveUser(user)` | Estado React | Qualquer fluxo que chame `setUser` | Não |
| `services/supabaseService.ts` | 308–316, 368–369 | Map insert/row → `User` | Supabase SELECT / defaults | — | Não |
| `services/supabaseService.ts` | 401–412, 393–426 | `saveUserToSupabase` → RPC | `user.dataPermissions` / `securitySettings` | Usuário autenticado (via RPC) | Não |
| `services/platformAuthorizationService.ts` | 90–102 | `updateOwnProfileAllowlisted` | Payload `p_fields` | `authenticated` | Não |
| `services/permissionsService.ts` | 29–111 | `normalizeDataPermissions`, `getUserPermissions`, `updateUserPermissions`, `hasPermission` | `user.dataPermissions` | Funções puras / Privacy UI | **Não** (consentimento UX; ver §6) |
| `pages/PrivacyPage.tsx` | 19, 27, 92–122 | Toggles privacidade / notificações | `user` + estado local | Usuário → `setUser` | Não |
| `services/databaseService.ts` | 697–699 | Persistência IndexedDB em `registerUser` | `userData` | Registro local / sync | Não |
| `services/demoService.ts` | 43–50 | Usuário demo | Constantes | Seed demo | Não |
| `services/studentManagementService.ts` | 47–128 | Defaults ao `registerUser` (aluno/treinador/recepcionista) | Hardcoded por `gymRole` | Staff **somente em fluxo IndexedDB/local** | Não |
| `hooks/usePermissions.ts` | (inteiro) | Permissões de staff | RPC plataforma + `loadGymRolePermissions` | — | **Sim**, mas **sem** usar JSONB `data_permissions` |
| `pages/PermissionsManagementPage.tsx` | 15–20 | Admin academia | `saveGymRolePermissions` (IndexedDB) | Admin UI | Sim para **roles**, não para JSONB `users` |

### 4.2 Backend SQL (repositório)

| Arquivo | Linha(s) | Papel |
|---------|----------|-------|
| `supabase/migrations/017_platform_authorization_foundation.sql` | 203–204, 174–216 | `update_own_profile`: atribui JSONB se chaves presentes em `p_fields` |
| `supabase/migrations/017_platform_authorization_foundation.sql` | 244–258 | `profile_update`: bloqueia alteração de `gym_role`, `role`, billing **no mesmo UPDATE**, não valida forma do JSONB |
| `supabase/schema.sql` | 39–51 | DDL e defaults |
| Scripts `create_default_users*.sql` | vários | Seed manual com JSON típico |

### 4.3 Não funcional (documentação, webhooks de exemplo, auditorias)

Inclui: `CRIAR_USUARIOS_PADROES.md`, `O_QUE_SUPABASE_ARMAZENA.md`, `docs/CODIGO_WEBHOOK_*.ts`, `FASE_IA_A36_*`, `FASE_IA_A37_*`, `comparar_campos_codigo_vs_banco.sql`, etc. — **sem** impacto direto no runtime salvo seeds manuais.

### 4.4 Ausências relevantes

- **Nenhuma** referência em `supabase/functions/*`.
- **Nenhum** `.from('users').update` em código TypeScript de produção (apenas exemplo em doc `CODIGOS_CONVITE_ACADEMIA.md`).
- **Nenhum** uso de `hasPermission()` / `getUserPermissions()` fora de `PrivacyPage` (e `hasPermission` importado em `PrivacyPage` **não é chamado** na página).

---

## 5. Fluxos de leitura e escrita

```mermaid
flowchart TB
  subgraph read [Leitura]
    SB[(Supabase users SELECT)]
    SB --> supabaseToUser[supabaseService.supabaseToUser]
    supabaseToUser --> UC[UserContext user]
    IDB[(IndexedDB users)]
    IDB --> UC
  end

  subgraph write_privacy [Escrita — Privacidade]
    PP[PrivacyPage toggles]
    PP --> setUser[UserContext.setUser]
    setUser --> saveIDB[databaseService.saveUser]
    saveIDB --> IDB
  end

  subgraph write_cloud [Escrita — Nuvem]
    Prof[ProfilePage / WelcomeSurvey / saveUserToSupabase]
    Prof --> RPC[RPC update_own_profile]
    RPC --> SB
  end

  UC -.->|sem chamada automática| Prof
```

### 5.1 Leitura

1. **Login / bootstrap:** `UserContext.loadStoredUser` prioriza perfil Supabase (`authService.getCurrentUserProfile`) → campos JSONB entram em `user` → cópia para IndexedDB (`saveUser`).
2. **Refresh pontual:** `getUserFromSupabase` faz `select('*')` na própria linha → mapeia JSONB para camelCase.

### 5.2 Escrita

| Caminho | Campos | Persistência nuvem |
|---------|--------|-------------------|
| `PrivacyPage` → `setUser` | `dataPermissions`, `securitySettings.securityNotifications` | **Apenas IndexedDB** via `UserContext` (não chama `saveUserToSupabase`) |
| `ProfilePage` / `WelcomeSurvey` → `saveUser` + `saveUserToSupabase` | Inclui JSONB se presentes no objeto `user` | **Sim** — RPC `update_own_profile` |
| `studentManagementService.registerUser` | Defaults `dataPermissions` | Depende se registro sobe a Supabase (fluxo legado/local predominante) |
| Webhooks / Edge (exemplos em docs) | Defaults em INSERT de perfil | **service_role** (fora do escopo de edição pelo titular) |
| Cliente PostgREST `UPDATE users` | Possível **se** RLS/grants permitirem | **Não auditado no Hosted** nesta fase; app TS **não** usa |

### 5.3 Dessincronia cliente–nuvem (achado operacional)

Alterações na página **Privacidade** atualizam o estado global e o IndexedDB, mas **não** disparam `saveUserToSupabase`. Até que outro fluxo salve perfil na nuvem, o Hosted pode conservar JSONB antigos; no próximo login, Supabase pode **sobrescrever** preferências locais ao recarregar perfil.

---

## 6. Matriz de permissões (conceitos)

| Mecanismo | Armazenamento | Usa `data_permissions`? | Usa `security_settings`? | Validado no backend? |
|-----------|---------------|-------------------------|----------------------------|----------------------|
| `usePermissions` / rotas admin | RPC + snapshot + IndexedDB `gym_role_permissions` | **Não** | **Não** | RPC plataforma / membership |
| `ProtectedRoute` | `usePermissions` | **Não** | **Não** | Indireto (RPC) |
| `permissionsService.getRolePermissions` | IndexedDB `gym_role_permissions` | **Não** | **Não** | **Não** (só cliente) |
| `permissionsService.hasPermission` (dados pessoais) | `user.dataPermissions` | **Sim** (3 chaves) | **Não** | **Não** — e **sem enforcement** em outros módulos |
| Bloqueio de gravação peso/treino/chat | — | **Não implementado** | — | — |
| `notificationService` / `useNotifications` | Permissão **browser** | **Não** | **Não** lê `securityNotifications` do perfil | — |

### 6.1 Matriz: flags `data_permissions` vs efeito real

| Flag | UI que exibe | Serviços que respeitam na gravação | Evidência |
|------|--------------|-------------------------------------|-----------|
| `allowWeightHistory` | `PrivacyPage` | **Nenhum** (peso segue `updateWeightHistory` / Supabase `weight_history`) | Grep sem uso fora privacidade/normalize |
| `allowWorkoutData` | `PrivacyPage` | **Nenhum** | Idem |
| `allowChatHistory` | `PrivacyPage` | **Nenhum** | Idem |

**Interpretação:** hoje são **preferências declaradas** + normalização defensiva no cliente, **não** controles de acesso efetivos.

---

## 7. Comparação com `update_own_profile` (IA-A.3.7 / migration 017)

### 7.1 Comportamento no repositório (017)

```sql
-- Trecho lógico (017_platform_authorization_foundation.sql)
data_permissions = CASE WHEN p_fields ? 'data_permissions' THEN p_fields->'data_permissions' ELSE data_permissions END,
security_settings = CASE WHEN p_fields ? 'security_settings' THEN p_fields->'security_settings' ELSE security_settings END,
-- WHERE id = auth.uid(); SECURITY DEFINER + GUC profile_update
```

| Propriedade | Avaliação |
|-------------|-----------|
| Escopo | Somente linha `id = auth.uid()` |
| Allowlist de **colunas** | Sim (nome, foto, antropometria, objetivo, os dois JSONB) |
| Allowlist de **chaves JSONB** | **Não** — objeto JSONB substituído integralmente |
| Bloqueio `gym_role` / `role` / billing no mesmo UPDATE | Sim, via `protect_users_billing_columns` + GUC `profile_update` |
| Grants esperados | `REVOKE ALL FROM PUBLIC`; `GRANT EXECUTE TO authenticated` |

### 7.2 Cruzamento IA-A.3.7

| Item | Estado |
|------|--------|
| R37-09 | Risco **P2** “Autorização UX” — auditar JSONB |
| A37-02 | Consulta READ-ONLY para `pg_get_functiondef(update_own_profile)` — **resultado não incorporado** neste relatório |
| A36-P2-01 | Titular pode alterar os dois JSONB — **consistente** com 017 |

**Nota:** Se o Hosted divergir de 017 (corpo, grants ou sobrecargas), o risco muda; isso exige colar saída A37-02 (fora do escopo de implementação desta fase).

### 7.3 `saveUserToSupabase` (cliente)

Envia `data_permissions` e `security_settings` como objetos TypeScript **sem** validação de schema antes do RPC — confia na RPC para escopo de linha, não para forma do JSON.

---

## 8. Evidências de validação backend

| Controle | Aplica-se a `data_permissions` / `security_settings`? |
|----------|--------------------------------------------------------|
| RPC `update_own_profile` | Escrita pelo titular; **sem** `jsonb` schema check |
| Trigger `protect_users_billing_columns` | **Não** impede UPDATE direto destes campos; no ramo `profile_update` impede apenas mudanças de colunas de privilégio/billing listadas |
| RLS `users` | **Não verificado no Hosted** aqui; determina se UPDATE direto além da RPC é possível |
| `normalizeDataPermissions` | **Somente cliente**, na leitura para UI |
| Edge Functions | Sem uso |

---

## 9. Caminhos de elevação de privilégio (análise)

| Cenário | Plausibilidade | Evidência |
|---------|----------------|-----------|
| Usuário grava JSONB com chaves “admin” falsas e ganha `usePermissions` | **Baixa / não evidenciada** | Hook ignora JSONB; usa RPC + `gym_role` / membership |
| Usuário altera `gym_role` via `data_permissions` aninhado | **Não** | Colunas separadas; trigger bloqueia mudança de `gym_role` em `profile_update` |
| Usuário altera próprio JSONB para enganar staff futuro | **Média (futuro)** | Staff poderia ler `select('*')` em `users` se política permitir; hoje app staff **não** consome campo para decisões |
| UPDATE direto PostgREST nos JSONB (bypass RPC) | **Indeterminada** | Depende RLS/grants Hosted; código app não usa `.update` |
| Recepcionista com `dataPermissions` “false” no cadastro local | **Local apenas** | `studentManagementService` — não altera papéis reais Supabase |
| Injeção de chaves legadas (`allowMealPlans`) | **Baixa** | Ignoradas por `normalizeDataPermissions`; podem permanecer no JSONB persistido |

**Nenhum** caminho evidenciado liga estes JSONB a `grant_platform_role_service`, `platform_admin_roles` ou billing.

---

## 10. Riscos classificados

| ID | Risco | Sev. | Base |
|----|-------|------|------|
| A38-R1 | JSONB aceito sem schema no servidor (`update_own_profile`) | **P2** | 017 + `saveUserToSupabase` |
| A38-R2 | Preferências de privacidade **não enforced** (flags não bloqueiam persistência de peso/treino/chat) | **P3** (LGPD/UX) | Ausência de `hasPermission` em serviços de dados |
| A38-R3 | Dessincronia Privacidade (IndexedDB) vs Supabase | **P3** | `PrivacyPage` sem `saveUserToSupabase` |
| A38-R4 | Nome `data_permissions` confunde com RBAC | **P3** | Colisão conceitual com `usePermissions` |
| A38-R5 | `securityNotifications` / `biometricEnabled` não ligados a serviços reais | **P3** | Dead / UI-only |
| A38-R6 | UPDATE direto em colunas JSONB se RLS fraca | **P2** (condicional) | Trigger não protege JSONB; Hosted não testado |
| A38-R7 | Staff SELECT em `users.*` expõe JSONB de alunos | **P2** (condicional) | Modelo de dados + políticas não revisadas aqui |

**Não classificado como vulnerabilidade de privilege escalation** no estado atual do código analisado.

---

## 11. Recomendações (sem implementação)

1. **Confirmar Hosted:** colar saída **A37-02** e comparar com **017**; registrar grants EXECUTE e sobrecargas.
2. **Schema JSONB no Postgres:** validar em `update_own_profile` (ou função auxiliar) apenas chaves permitidas e tipos booleanos; rejeitar chaves desconhecidas ou limitar tamanho do documento.
3. **Privacidade:** em `PrivacyPage` (ou efeito dedicado), chamar `saveUserToSupabase` / `updateOwnProfileAllowlisted` após toggles — ou documentar que preferências são só locais.
4. **Enforcement ou honestidade de UI:** ou implementar checagens `hasPermission` antes de gravar peso/treino/chat, ou renomear UI para “preferências declaradas” até haver enforcement.
5. **Renomear no produto/docs** (`privacy_preferences` / `user_privacy_settings`) para reduzir confusão com RBAC de academia.
6. **RLS:** garantir que `authenticated` **não** possa `UPDATE users` fora da RPC (defesa em profundidade), independentemente do trigger.
7. **Staff:** se no futuro treinadores lerem consentimento do aluno, obter via RPC que valida vínculo academia–aluno, não `select('*')` genérico.

---

## 12. Confirmações desta fase

| Item | Status |
|------|--------|
| Auditoria READ-ONLY | **Sim** |
| Código funcional alterado | **Não** |
| Migrations / SQL de escrita criados | **Não** |
| Comandos no Supabase Hosted | **Não executados** |
| Commit / push / deploy | **Não** |

---

## 13. Referências cruzadas

- `docs/audits/FASE_IA_A36_AUDITORIA_EXPOSICAO_DADOS.md` — §7 `update_own_profile`, A36-P2-01  
- `docs/audits/FASE_IA_A37_RECONCILIACAO_FINAL_SEGURANCA_HOSTED.md` — R37-09, matriz `update_own_profile`  
- `docs/sql/FASE_IA_A37_CONSULTAS_COMPLEMENTARES_READONLY.sql` — bloco A37-02  
- `supabase/migrations/017_platform_authorization_foundation.sql` — fonte de verdade local da RPC  
- `docs/FASE_021A_PLATFORM_AUTHORIZATION.md` — `saveUserToSupabase` restrito à RPC  

---

*Fim do relatório IA-A.3.8.*