# FASE UX — Reestruturação da tela de login (FitCoach.IA)

**Data:** 2025-12-06  
**Classificação:** **CONCLUÍDA LOCALMENTE**

---

## A. Diagnóstico da tela anterior

### Rota e componente

| Item | Localização |
|------|-------------|
| Rota `#/login` | `routes/routeConfig.ts` (`policy: public`) |
| Renderização | `routes/AppAuthenticatedPages.tsx` → `LoginPage` |
| Componente principal | `pages/LoginPage.tsx` (~1.800 linhas — lógica + modais) |

### Serviços e fluxos de autenticação

| Fluxo | Implementação | Observação |
|-------|-----------------|------------|
| Login e-mail/usuário + senha | `handleLogin` — Supabase Auth, fallback IndexedDB, demo `dev123`, alias admin | Lógica intacta na `LoginPage` |
| Token na URL | `handleTokenLogin` | Base64 `userId:timestamp` |
| Recuperação de senha | Modal `showForgotPassword` — `resetPassword` (IndexedDB local) | Não expõe existência de conta no servidor além do texto genérico existente |
| Cadastro profissional/academia | Modal `showSignup` + `signupUiContext: admin_register` | Supabase signup + perfil |
| Primeiro acesso aluno | Botão abre modal `student_first` | **Código da academia não é digitado no login** — instrução para `#/academy-join` pós-login (oficial) |
| Vínculo aluno existente | `#/academy-join` — `AcademyJoinPage` + `joinCodeService` | Depende de RPC no Hosted |
| Convite `?invite=` legado | `useEffect` → `inviteError` informativo | Redireciona conceitualmente para join code |
| Tema claro/escuro | `ThemeContext` | Mantido |

### Problemas de UX identificados (pré-mudança)

1. **Hierarquia invertida:** blocos verdes “Primeiro acesso” e “Sou academia” **acima** do formulário de login (dominavam a tela).
2. **Copy longa** no cabeçalho misturando login, convite e cadastro.
3. **“Já tenho conta”** como terceira seção — confundia usuários recorrentes.
4. Formulário de login **abaixo da dobra** em viewports comuns (ex. screenshot do usuário).

### Componentes relacionados (não alterados nesta fase)

- `pages/AcademyJoinPage.tsx` — código compartilhado pós-login  
- `components/LoginOrRegister.tsx` — fluxo alternativo em outras telas  
- `services/databaseService.ts`, `supabaseService`, `inviteService`, `joinCodeService`

---

## B. Implementação

### Arquivos criados

| Arquivo | Função |
|---------|--------|
| `components/login/LoginScreen.tsx` | Layout principal (login dominante + ações secundárias) |
| `components/login/__tests__/LoginScreen.test.tsx` | 11 testes de UI/comportamento |
| `src/jest-react19-act-prelude.js` | Ambiente Jest React 19 (`act`) |
| `src/reactDomTestUtilsShim.js` | Shim `react-dom/test-utils` para RTL |

### Arquivos modificados

| Arquivo | Mudança |
|---------|---------|
| `pages/LoginPage.tsx` | Usa `LoginScreen`; handlers `openStudentSignup` / `openProfessionalSignup`; modais preservados |
| `jest.config.js` | `setupFiles` + mapper test-utils |
| `src/setupTests.ts` | Complemento `IS_REACT_ACT_ENVIRONMENT` |

### Nova hierarquia visual (estado inicial)

1. Logo  
2. **Bem-vindo de volta**  
3. Subtítulo: *Entre na sua conta para continuar seus treinos.*  
4. Formulário: usuário/e-mail, senha, mostrar/ocultar, **Esqueci minha senha**, **Entrar**  
5. Separador “ou”  
6. **Primeiro acesso? Tenho código de convite** → mesmo modal `student_first`  
7. **Sou academia ou profissional — Criar conta** → mesmo modal `admin_register`  
8. Tema: canto superior discreto  

### Fluxos preservados (sem mudança de regra)

- Mecanismo oficial de código compartilhado (`#/academy-join`) — texto no modal de cadastro aluno  
- Cadastro e login Supabase / IndexedDB / demo  
- Recuperação de senha em modal dedicado (`data-testid="login-forgot-modal"`)  
- Sem nova autenticação paralela; sem armazenamento de credenciais  

### Responsividade

- `min-h-[100dvh]`, `max-w-[420px]`, `auth-field` 44px, `safe-area-inset-bottom`  
- `touch-manipulation` no botão Entrar  
- Tema compacto em mobile (rótulo oculto em `sm+` apenas ícone)  

---

## C. Testes

| Verificação | Resultado |
|-------------|-----------|
| `LoginScreen.test.tsx` (11 casos) | **11/11 pass** |
| `npm test` (suite completa) | **261 pass / 2 fail / 263 total** |
| `npm run build` | **OK** |

**Melhoria collateral:** ambiente Jest com `NODE_ENV=development` no prelúdio reduziu falhas `React.act` de **20 → 2** (restantes em `Button.test.tsx` — assertion de classe, não `act`).

### Cobertura dos casos solicitados

| # | Caso | Teste |
|---|------|--------|
| 1 | Renderização inicial | ✓ título, campos, Entrar |
| 2 | Login válido (callback) | ✓ `onSubmitLogin` |
| 3 | Campos vazios | ✓ `required` HTML5 |
| 4 | Mostrar/ocultar senha | ✓ toggle + tipo `text` |
| 5 | Recuperação de senha | ✓ `onForgotPassword` |
| 6 | Primeiro acesso aluno | ✓ `onStudentFirstAccess` |
| 7 | Cadastro profissional | ✓ `onProfessionalSignup` |
| 8 | Retorno ao login | Modal signup/fechar (manual QA; cancelar modal existente) |
| 9 | Loading/erro | ✓ disabled + mensagem |
| 10 | Fluxos preservados | Lógica não removida em `LoginPage` |

Testes E2E de Supabase não incluídos (fora de escopo; sem Hosted).

---

## D. Pendências

| Pendência | Tipo |
|-----------|------|
| 2 falhas em `components/ui/__tests__/Button.test.tsx` (classe CSS esperada) | Pré-existente / cosmético |
| `LoginOrRegister.tsx` ainda com UX legada em outras rotas | Local — fora escopo desta tela |
| Join code / RPC — validação produção | Hosted |
| Teste integrado `LoginPage` + Supabase mock | Opcional futuro |

---

## E. Declaração de escopo

- [x] Nenhuma alteração no Supabase Hosted  
- [x] Nenhum SQL / migration / RLS / RPC / Edge Function  
- [x] Nenhuma alteração de auth backend, Stripe ou Cakto  
- [x] Nenhum deploy, commit ou push  
- [x] Nenhum secret solicitado ou exposto  

---

*Aguardando novas instruções.*