# FASE 023-C.1.2 — Avaliação: projeto de testes como staging oficial

**Data:** 2025-11-24  
**Modo:** READ-ONLY — sem conexão Supabase, sem SQL, sem `.env`, sem commit.  
**Não autoriza** usar o candidato como staging nem executar migrations.

---

## Classificação (Etapa 5)

| Classificação | Aplicável |
|---------------|-----------|
| CANDIDATO APTO A SER STAGING | ☐ |
| CANDIDATO APTO COM RESSALVAS | ☐ |
| CANDIDATO NÃO APTO | ☐ |
| **INFORMAÇÕES INSUFICIENTES** | ☑ |

**Motivo:** o repositório **não** liga o “projeto de testes” declarado pelo usuário a um **Project Ref** documentado como teste/staging. Há **múltiplos refs** em guias legados, sem rótulo de ambiente. Critérios operacionais (dados reais, webhooks, produção separada) exigem confirmação no **Dashboard** — não disponível nesta fase.

> Após o usuário confirmar itens da §7, reclassificar para APTO / APTO COM RESSALVAS / NÃO APTO e preencher `FASE_023_STAGING_IDENTIFICATION.md` manualmente.

---

## Etapa 1 — Auditoria documental

### Documentos 023 (requisitos para staging oficial)

| Documento | Exige para designar staging |
|-----------|------------------------------|
| `FASE_023_STAGING_IDENTIFICATION.md` | Nome, org, **Project Ref**, URL, responsável, data, evidência, **independência da produção** |
| `FASE_023_B3_3_GATE_APROVACAO_STAGING.md` | Gate **A** (projeto exclusivo autorizado) antes de qualquer apply |
| `FASE_023_C1_PRONTIDAO_STAGING.md` | Staging distinto; ambiguidade de refs; runbook 020b antes do FE |
| `FASE_023_B3_2_STAGING_OPERACIONAL.md` | Backup, pré-cheques SQL, mesmo ciclo 020a+020b |

### Documentação de ambientes no projeto (fit geral)

| Achado | Implicação |
|--------|------------|
| **Um** par `VITE_SUPABASE_URL` + `VITE_SUPABASE_ANON_KEY` por build (`env.example`, `supabaseService.ts`) | Staging é escolha de **qual projeto** alimenta o build — não há variável `*_STAGING` versionada |
| `demoSeedGuard`: bloqueia seed demo em `*.supabase.co` | Reduz risco acidental de seed em Hosted; **não** substitui política staging |
| `GUIA_CONFIGURACAO_PRODUCAO.md` menciona “Staging” no título de teste de webhook | Usa placeholder `[SEU_PROJETO]` — **não** registra ref de staging |
| Fases 023 | Única trilha formal de staging para cupons |

**Conclusão Etapa 1:** a arquitetura do app **permite** apontar o frontend para um projeto Supabase de testes, mas a **governança** exige registro manual (Seção 1 de `FASE_023_STAGING_IDENTIFICATION.md`) e gates A–L. Nada no repo **nomeia** o projeto de testes do usuário.

---

## Etapa 2 — Inventário local de referências (sem `.env`)

### Project refs `*.supabase.co` em arquivos versionados (amostra)

| Project Ref | Ocorrência (tipo) | Finalidade no repo |
|-------------|-------------------|-------------------|
| `dbugchiwqwnrnnnsszel` | Muitos `docs/`, `supabase/*.md`, webhooks Cakto, cron SQL de exemplo | **Não declarada** |
| `naywfhxyjlfzqhmcklzd` | `docs/DEPLOY_WEBHOOK_MANUAL.md` (`supabase link`) | **Não declarada** |
| `hflwyatppivyncocllnu` | `CONFIGURAR_SUPABASE.md`, `GUIA_RAPIDO_ENV.md`, `CONFIGURAR_PRODUCAO.md`, `env.example.txt` (comentário) | **Exemplo** em guias de setup |
| `seu-projeto` / `seu-project-ref` | Placeholders | N/A |

### Palavras-chave ambiente

| Termo | No repositório |
|-------|----------------|
| `staging` | Fases 023; título parcial em `GUIA_CONFIGURACAO_PRODUCAO.md` (webhook); **sem** ref fixo |
| `produção` / `production` | Vários guias; `CONFIGURAR_PRODUCAO.md`; Vercel env |
| `ambiente de teste` | **Não** aparece ligado a um Project Ref |
| `desenvolvimento` / `local` | `localhost:3000`, Supabase local opcional, PG harness 023 |

### Backend / Edge

- Edge Functions usam `SUPABASE_URL` / keys via **secrets do projeto** no Dashboard (não versionados).
- Webhooks Cakto/Stripe na documentação apontam predominantemente para URLs com ref **documentado** (ver tabela acima) — **não classificado** como teste vs produção.

**Não inferir** qual ref é o “projeto de testes” do usuário.

---

## Etapa 3 — Critérios para aceitar o projeto existente como staging

Candidato considerado: **“Projeto Supabase ativo descrito pelo usuário como ambiente de testes”** (identidade técnica = **a confirmar**).

| # | Critério | Evidência no repo | Status |
|---|----------|-------------------|--------|
| 1 | Independente da produção | Múltiplos refs em docs; app usa uma URL por deploy | **PENDENTE DE CONFIRMAÇÃO HUMANA** (Dashboard: qual ref é teste vs prod) |
| 2 | Dados reais de clientes/usuários | Não verificável offline | **PENDENTE** |
| 3 | Uso por outros devs/apps | Webhooks/docs referenciam refs fixos | **PENDENTE** (Cakto, Vercel, outros `.env` locais) |
| 4 | Dependências externas | Cakto webhook, Stripe webhook, cron `check-subscription-renewals` | **PENDENTE** se apontam para o mesmo projeto candidato |
| 5 | Migrations sem afetar outros sistemas | Migrations 020a–021 alteram RPCs/tabelas cupom + RLS | **PENDENTE** se projeto compartilhado com tráfego “quase prod” |
| 6 | Backup e recuperação | Supabase PITR/backups — feature do plano | **PENDENTE** (Dashboard → Database → Backups) |

### Arquitetura FitCoach.IA — compatibilidade documental

| Aspecto | Avaliação |
|---------|-----------|
| Frontend pode usar projeto de testes | **Sim** — via `VITE_SUPABASE_URL` no ambiente de deploy staging |
| Pacote 020a/020b/021 aplicável a qualquer projeto com baseline cupom | **Sim**, se pré-requisitos 010–019/baseline cupom existirem no alvo |
| Exigência 023 de staging **≠** produção | **Política** — não impedida tecnicamente se mesma URL for usada em prod e teste (seria **NÃO APTO**) |
| Criar **novo** projeto Supabase | Usuário informou **não autorizado** — reutilizar teste é caminho esperado **se** aprovado |

---

## Etapa 4 — Proposta de identificação (sem preencher ref/URL/org)

### Identificação candidata

| Campo | Proposta (não preenchida) |
|-------|---------------------------|
| Perfil | Projeto Supabase **já existente**, rotulado pelo usuário como **ambiente de testes** |
| Project Ref oficial staging | _A confirmar pelo usuário no Dashboard (Settings → General)_ |
| URL | _A confirmar: `https://<ref>.supabase.co`_ |
| Nome do projeto / Organização | _A confirmar no Dashboard_ |
| Relação com refs do repo | _O usuário deve declarar se o projeto de testes é, ou não, um de: `dbugchiwqwnrnnnsszel`, `naywfhxyjlfzqhmcklzd`, `hflwyatppivyncocllnu`, ou outro_ |

### Evidências locais (somente repositório)

- Fases 023 preveem staging sem exigir projeto novo.
- Gates impedem apply sem identificação formal.
- Três refs distintos em documentação aumentam risco de confundir teste com integrações webhook.
- Testes de cupom **locais** (PG 18) não validam o Hosted candidato.

### Riscos de reutilizar o projeto de testes como staging 023

| Risco | Descrição |
|-------|-----------|
| R1 | Projeto de testes = mesmo ref usado em docs de **webhook Cakto** → migrations/RLS podem quebrar billing em “teste” usado como homologação real |
| R2 | Ref de teste = ref apontado por **Vercel produção** ou app publicado | Staging deixa de ser isolado |
| R3 | Dados reais ou cópia de prod no projeto teste | Rollback/migrations têm impacto de privacidade |
| R4 | Outros membros com `.env.local` apontando para o mesmo ref | Testes manuais concorrentes com 020a–021 |
| R5 | Estado desconhecido das migrations **010–019** | 020a pode falhar ou comportar-se diferente do harness local |
| R6 | Dois refs em docs (`dbug…` vs `nayw…`) sugerem histórico de troca de projeto | Documentação operacional desatualizada |

### Critérios de aprovação (designar como staging oficial Fase 023)

Aprovar candidato **somente se** o usuário confirmar **no Dashboard**:

1. Project Ref do projeto de testes ≠ Project Ref usado como **produção** (se existir produção separada).
2. Backups/PITR habilitados ou plano de backup manual antes de 020a.
3. Pré-cheques SQL (B3.2 §2) executáveis sem bloqueio crítico (duplicatas, etc.).
4. Aceite de que webhooks Cakto/Stripe **deste** projeto podem ser impactados ou estão desligados/staging dedicados.
5. Frontend de staging (quando existir) usará **somente** a URL deste projeto — não a de produção.
6. Compromisso de ciclo **020a+020b** antes de publicar FE que aplica cupom.

### Critérios de rejeição

Rejeitar candidato se **qualquer** item for verdadeiro:

1. Mesmo Project Ref que produção ou app publicado para usuários finais.
2. Webhooks de pagamento **produção** Cakto/Stripe apontando para este projeto **sem** plano de desvio.
3. Impossibilidade de backup antes das migrations.
4. Dados de clientes reais **sem** aceite formal de risco e janela de manutenção.
5. Incapacidade de confirmar baseline `coupons` / `user_coupon_links` / apply legado.

---

## Etapa 5 — Checklist pós-confirmação (para `FASE_023_STAGING_IDENTIFICATION.md`)

Após reclassificação, o responsável preenche:

- [ ] Seção 1 completa com evidência (sem secrets).
- [ ] Tabela de esclarecimento dos refs legados (§2 de `FASE_023_STAGING_IDENTIFICATION.md`).
- [ ] Gate A marcado apenas com aprovação registrada.

---

## 7. O que o usuário deve confirmar manualmente no Supabase Dashboard

**Sem expor chaves.** Anotar apenas ref, nome e flags.

| # | Onde no Dashboard | Pergunta | Anotar |
|---|-------------------|----------|--------|
| 1 | **Settings → General** | Nome do projeto e **Reference ID** — é este o “ambiente de testes”? | Ref: ______ Nome: ______ |
| 2 | **Settings → General** | Organização (slug/nome) | ______ |
| 3 | Comparar com Vercel/hosting e outros refs do repo | Existe **outro** projeto Supabase usado como produção? Qual ref? | Produção ref: ______ ou “único projeto” |
| 4 | **Database → Backups** / **Infrastructure** | PITR ou backups agendados habilitados? | ☐ Sim ☐ Não |
| 5 | **Authentication → Users** (contagem apenas) | Há usuários que parecem reais (e-mails de clientes) vs só teste? | ______ |
| 6 | **Edge Functions** | `cakto-webhook`, `stripe-webhook`, `check-subscription-renewals` deployadas neste projeto? | ☐ |
| 7 | **Settings → API** (não copiar keys) | Este projeto é o mesmo cuja URL aparece na config Cakto hoje? | ☐ Sim ☐ Não ☐ Desconhecido |
| 8 | **SQL Editor** (só leitura quando autorizado) | Tabelas `coupons`, `user_coupon_links` existem? Constraint `unique_user_coupon_link`? | ☐ (futuro, pós-GO) |
| 9 | **Logs → API** | Chamadas recentes a `check_coupon_payment_access` | ☐ Sim ☐ Não (amostra 30d) |
| 10 | **Database → Extensions / Migrations** (se visível) | Migrations 010–019 ou equivalente já aplicadas? | ______ |

### Cruzamento obrigatório com refs do repositório

Informar explicitamente:

| Ref no repo | O projeto de testes é este? (usuário) |
|-------------|----------------------------------------|
| `dbugchiwqwnrnnnsszel` | ☐ Sim ☐ Não |
| `naywfhxyjlfzqhmcklzd` | ☐ Sim ☐ Não |
| `hflwyatppivyncocllnu` | ☐ Sim ☐ Não |
| Outro: ______ | ☐ |

---

## Confirmações da fase 023-C.1.2

| Restrição | Cumprida |
|-----------|----------|
| Sem conexão Supabase / SQL / migrations | Sim |
| Sem leitura `.env` | Sim |
| Sem preencher ref/URL/org por inferência | Sim |
| Sem atribuir finalidade aos refs sem usuário | Sim |

---

*Próximo passo humano: responder §7, reclassificar este documento, então preencher `FASE_023_STAGING_IDENTIFICATION.md`. Ainda não é GO de execução.*