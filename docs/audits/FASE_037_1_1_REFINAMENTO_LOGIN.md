# FASE 037.1.1 — Refinamento de texto da página de Login

**Data:** 2025-12-02  
**Escopo:** Apenas copy na seção **Primeiro acesso** — sem estrutura, rotas, auth ou backend.

---

## Alteração solicitada

| Antes | Depois |
|-------|--------|
| Já possui conta? Entre na seção abaixo e, após o login, use Vincular à academia (#/academy-join) para adicionar outro vínculo. | Já possui uma conta? Entre normalmente e, depois, acesse a opção Vincular à academia para adicionar um novo vínculo. |

---

## Arquivo modificado

- `pages/LoginPage.tsx` — parágrafo auxiliar dentro da seção **Primeiro acesso** (classes `text-xs text-[var(--muted-foreground)]` inalteradas).

---

## Validação

| Item | Resultado |
|------|-----------|
| Estrutura visual (seções, botões, modal) | **Inalterada** |
| Rotas / serviços / auth / convite | **Inalterados** |
| Outras seções (cabeçalho, admin, login) | **Inalteradas** |
| Tema claro / escuro | Texto usa `text-[var(--muted-foreground)]` — contraste e legibilidade **preservados** nos dois temas |
| Build obrigatório desta micro-fase | Não exigido na spec; alteração é apenas string em JSX |

---

## Restrições respeitadas

- Sem alteração em Supabase, migrations, Hosted, deploy, commit ou push.
- Sem referência técnica `#/academy-join` no copy voltado ao usuário (comportamento da rota no app permanece o mesmo).

---

## Conclusão

Fase **037.1.1** concluída: refinamento de texto aplicado conforme solicitado.