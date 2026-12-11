# Guia de divulgação e atendimento ao cliente — FitCoach.IA

Este documento define **qual link compartilhar**, **como explicar o produto** e **o que o cliente deve fazer** do primeiro contato até o uso do app.

---

## Resposta rápida: qual link usar?

| Situação | Link recomendado |
|----------|------------------|
| **Divulgação geral (redes, anúncios, WhatsApp)** | Página de vendas (planos e checkout) |
| **Pessoa que só quer “conhecer” o app** | App → landing |
| **Cliente que já comprou** | App → login (com código do e-mail, se houver) |
| **Academia / B2B** | Página de vendas → seção academias |
| **Personal trainer** | Página de vendas → seção personal |
| **Recarga de voz / créditos** | Página de vendas → recargas |

**Regra prática:** para **vender**, compartilhe a **página de vendas**. Para **usar** o sistema (trial, login, treinos), compartilhe o **app**.

---

## Links oficiais (copiar e colar)

### Página de vendas (compra e planos)

Esta é a página onde o cliente **vê preços, escolhe o plano e paga na Cakto**. O app redireciona para ela quando alguém clica em “Assinar” ou “Planos” sem assinatura ativa.

| Público | URL |
|---------|-----|
| **Home (visão geral)** | https://pagina-de-vendas-fit-coach-ai.vercel.app |
| **Planos individuais (B2C, com IA)** | https://pagina-de-vendas-fit-coach-ai.vercel.app/#pricing |
| **Academias (B2B, com IA)** | https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=b2b |
| **Academias (sem IA / manual)** | https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=b2b_manual |
| **Individuais (sem IA / manual)** | https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=b2c_manual |
| **Personal trainers** | https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=personal |
| **Recargas (voz, turbo, etc.)** | https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=recharge |

### App FitCoach.IA (produto / demonstração / uso diário)

| Uso | URL |
|-----|-----|
| **Entrada padrão** | https://fit-coach-ia.vercel.app/ |
| **Landing (primeira visita)** | https://fit-coach-ia.vercel.app/#/landing |
| **Login / cadastro** | https://fit-coach-ia.vercel.app/#/login |
| **Login com código de convite** | `https://fit-coach-ia.vercel.app/#/login?invite=CODIGO` |
| **Apresentação em vídeo** | https://fit-coach-ia.vercel.app/#/presentation |

> **Nota:** a rota `#/premium` dentro do app **não é** a vitrine principal de vendas. Usuários sem assinatura ativa são **redirecionados** para a página de vendas externa. Por isso, na divulgação comercial, prefira sempre o link da **página de vendas**.

---

## Devo compartilhar a página de vendas com os planos?

**Sim, na maioria dos casos.**

- **Anúncios, bio do Instagram, cartão, e-mail marketing, proposta comercial:** use a página de vendas (home ou seção `#pricing` / `activePage=b2b`, conforme o público).
- **Demonstração ao vivo:** pode abrir o **app** (`#/landing` ou `/`) para mostrar treinos, IA e interface; ao fechar a venda, envie o link da **página de vendas** para pagamento.
- **Suporte pós-venda:** envie o **app** + instrução para usar o **código** recebido por e-mail (academias e convites).

O fluxo desenhado no sistema é:

1. Cliente conhece (app ou materiais de marketing).
2. Cliente **compra** na página de vendas → **Cakto**.
3. Webhook ativa plano / gera códigos → **e-mail automático**.
4. Cliente **entra no app** com login ou código de convite.

---

## Como explicar o FitCoach.IA ao cliente (30 segundos)

> O **FitCoach.IA** é uma plataforma de treino físico com inteligência artificial: planos de treino personalizados, biblioteca de exercícios, prescrição para alunos, chat com IA (texto e voz), relatórios de progresso e gestão para academias e personal trainers. Você escolhe o plano no site, paga de forma segura e recebe por e-mail o acesso ao aplicativo.

### Versão para pessoa física (B2C)

- Trial de **3 dias** pode ser iniciado pelo **cadastro no app** (com ou sem IA, conforme a opção na landing/login).
- Após o trial, para continuar com IA e limites completos: assinar em **Planos individuais** na página de vendas.

### Versão para academia (B2B)

- Planos por **número de licenças/alunos** (Starter, Growth, Pro, etc.).
- Após a compra, a academia recebe **código mestre / convites** por e-mail para cadastrar administrador e alunos.
- Detalhes operacionais: ver também `GUIA_COMPLETO_PARA_CLIENTE.md` na raiz do projeto.

### Versão para personal trainer

- Planos **Team** (quantidade de clientes).
- Link direto: `?activePage=personal` na página de vendas.

---

## Mensagens prontas (WhatsApp / redes)

### Divulgação — público geral (B2C)

```
Conheça o FitCoach.IA: treino com IA no bolso 

Veja os planos e assine aqui:
https://pagina-de-vendas-fit-coach-ai.vercel.app/#pricing

Quer testar antes? Acesse o app e crie sua conta:
https://fit-coach-ia.vercel.app/#/landing
```

### Divulgação — academias

```
FitCoach.IA para sua academia: gestão de alunos + IA para treino e acompanhamento.

Planos para academias (licenças inclusas):
https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=b2b

Dúvidas? Responda esta mensagem que te ajudamos a escolher o pack ideal.
```

### Divulgação — personal trainer

```
Organize seus alunos com IA: planos, acompanhamento e ferramentas FitCoach.IA.

Planos Personal:
https://pagina-de-vendas-fit-coach-ai.vercel.app/?activePage=personal
```

### Pós-compra (enviar quando o pagamento confirmar)

```
Pagamento confirmado! 🎉

1) Confira seu e-mail (inclusive spam) — lá estão login, códigos e instruções.
2) Acesse o app: https://fit-coach-ia.vercel.app/#/login
3) Se recebeu código de convite, use o link:
   https://fit-coach-ia.vercel.app/#/login?invite=SEU_CODIGO

Qualquer dificuldade, envie print do e-mail (sem expor senha) que te orientamos.
```

---

## Passo a passo para o cliente (do zero ao uso)

### Caminho A — Quer comprar direto

1. Abrir a **página de vendas** (link da tabela acima).
2. Escolher plano e clicar em assinar.
3. Concluir pagamento na **Cakto**.
4. Aguardar e-mail com acesso / códigos.
5. Entrar em https://fit-coach-ia.vercel.app/#/login e completar cadastro se necessário.

### Caminho B — Quer testar antes (trial)

1. Abrir https://fit-coach-ia.vercel.app/#/landing
2. Seguir o fluxo (deslizar CTA / ir para login) e **criar conta**.
3. Escolher trial **com IA** ou **sem IA** (3 dias).
4. Usar o app; ao expirar o trial, o sistema direciona para **renovar na página de vendas**.

### Caminho C — Academia já comprou

1. Administrador usa **código mestre** ou convite do e-mail no cadastro/login.
2. Configura dados da academia em **Configurações**.
3. Cadastra alunos (convites ou importação) — ver `GUIA_COMPLETO_PARA_CLIENTE.md`.

---

## O que **não** fazer na divulgação

- Não prometer link de pagamento diferente do fluxo Cakto configurado nos planos.
- Não compartilhar apenas `#/premium` do app esperando que o cliente veja todos os planos — ele será redirecionado para a página externa.
- Não enviar credenciais de administrador ou chaves de API.
- Não garantir funcionalidades que dependem de plano (IA ilimitada, voz, etc.) sem o cliente estar no plano correto.

---

## Checklist antes de divulgar

- [ ] Abrir a **página de vendas** no celular e no desktop; testar um botão de assinatura até a Cakto (sem concluir pagamento, se preferir).
- [ ] Abrir o **app** (`#/landing`), criar conta de teste e validar trial.
- [ ] Confirmar que e-mails pós-compra (Cakto + webhook Supabase) estão chegando.
- [ ] Definir **um link principal** na bio (recomendado: home ou `#pricing` da página de vendas).
- [ ] Ter resposta padrão para “não recebi o e-mail” (spam, reenvio, suporte Cakto).
- [ ] Documento interno de preços alinhado com a página de vendas (valores podem mudar — sempre confira o site).

---

## Referência técnica (equipe)

- URLs centralizadas em: `constants/salesPage.ts`
- App em produção: `https://fit-coach-ia.vercel.app`
- Página de vendas: `https://pagina-de-vendas-fit-coach-ai.vercel.app`
- Fluxo completo pagamento → webhook: `docs/COMO_FUNCIONA_O_SISTEMA_COMPLETO.md`
- Operação academia pós-compra: `GUIA_COMPLETO_PARA_CLIENTE.md`
- Apresentação comercial do produto: `docs/APRESENTACAO_SISTEMA_CLIENTE.md`

---

## Resumo em uma frase

**Divulgue a página de vendas para converter; use o app para demonstrar e para o dia a dia do cliente depois da compra.**
