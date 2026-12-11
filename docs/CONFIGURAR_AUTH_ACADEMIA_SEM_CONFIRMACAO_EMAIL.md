# Confirmação de e-mail (decisão atual)

**Confirm email** permanece **ATIVO** no Supabase:

> Users will need to confirm their email address before signing in for the first time.

## Fluxo esperado (aluno com código da academia)

1. Cadastro em **Sou aluno** + **código da academia**.
2. Abrir o **link no e-mail** (pode redirecionar para a Vercel → `#/login` — isso é normal).
3. **Login** com e-mail e senha.
4. Se o vínculo não foi aplicado no cadastro, o app usa o código guardado em `sessionStorage` no login, ou o aluno vai em **Vincular à academia** (`#/academy-join`).

## Edge Function `confirm-academy-join-signup`

Existe no repositório como **rascunho não utilizado** (auto-confirmação foi desconsiderada). **Não fazer deploy** enquanto Confirm email estiver ligado.

## Suporte / testes

- **Authentication → Users → Confirm user** para contas de teste sem abrir o e-mail.
- Garantir perfil em `public.users` (`handle_new_user` ou SQL de reparo se órfão no Auth).

## Reset de senha (e-mail do Supabase)

O app trata `type=recovery` na URL e abre o modal **Definir nova senha** em `#/login`.

**Authentication → URL configuration** (Hosted):

| Campo | Valor recomendado |
|--------|-------------------|
| **Site URL** | `https://fit-coach-ia.vercel.app/` (sem `#/landing`) |
| **Redirect URLs** | `https://fit-coach-ia.vercel.app/`, `https://fit-coach-ia.vercel.app/#/login`, `http://localhost:3000/`, `http://localhost:3000/#/login` |

Evite usar só `#/landing` como destino do e-mail: o roteador pode descartar os tokens do link antes do login. Após deploy com o fix de recovery, peça novo e-mail **Reset password** ou use **Update user** no painel para definir senha manualmente.

O modal **Esqueci a senha** na tela de login continua sendo para contas **locais** (username no IndexedDB), não para o reset enviado pelo painel Supabase.