# MASTER-03.5 — Homologação pós-apply (055 → 059)

**Data documental:** 2026-12-17  
**Objeto:** `public.check_company_operational_access(UUID)` endurecida na migration **059**  
**Pacote:** `055` → `056` → `057` → `058` → `059`  
**SQL READ-ONLY:** [`docs/sql/MASTER_035_HOSTED_READ_ONLY.sql`](../sql/MASTER_035_HOSTED_READ_ONLY.sql)

---

## 1. Resumo executivo

| Item | Estado |
|------|--------|
| Apply 055–059 no Hosted | **Concluído** (executor humano — sucesso, sem linhas retornadas) |
| Correções V-01 / V-02 / V-03 | **Ativas no banco** após 059 |
| V-04 (`current_period_end` NULL) | **Ativo** — código `subscription_period_unknown` |
| App (middleware + RPC service) | **Alinhado** no repositório local |
| Validação estrutural SQL (§4, §6) | **OK** — heurística 059 + V-04 contagem 0 (evidência abaixo) |
| Validação estrutural SQL (§1–§3, §5) | **Recomendado** — catálogo e GRANTs (não colados no relatório) |
| Validação funcional (JWT / app) | **Pendente** — bloco 7 do SQL + smoke UI |
| **Veredito homologação** | **Aprovado com ressalvas** — SQL §4/§6 OK; smoke app opcional |

---

## 2. O que validar agora (ordem)

### 2.1 Catálogo e grants (~2 min)

Colar e executar **§1–§5** de `MASTER_035_HOSTED_READ_ONLY.sql`.

| Check | Critério de aceite |
|-------|-------------------|
| RPC `check_company_operational_access` | Existe, `SECURITY DEFINER` |
| Helper `_user_may_query_company_operational_access` | Existe |
| GRANT helper | **Sem** `EXECUTE` para `authenticated` / `anon` |
| GRANT RPC | `EXECUTE` para `authenticated` e `service_role` |
| Heurística corpo 059 | Sem `commercial_kind` no JSON de retorno; com `subscription_period_unknown` |

Anote horário e capturas dos resultados (sem secrets).

### 2.2 Diagnóstico V-04 (§6)

Se `companies_subscription_without_period_end > 0`, empresas afetadas **não** devem receber `operational_ok` enquanto o período não for corrigido via fluxo billing (webhook/RPC service) — comportamento intencional fail-closed.

### 2.3 Testes funcionais (§7 — opcional no Editor)

Usar três UUIDs reais de **staging/teste**:

1. Usuário **sem** vínculo consultando empresa existente → `ok: false`, `code: forbidden`.
2. Aluno ou staff **vinculado** → `ok: true` e (`operational_ok` ou código operacional negativo coerente, ex. `manual_payment_not_confirmed`).
3. Consulta a UUID de empresa inexistente (não super admin) → `forbidden` (não distinguir existência).
4. Super Admin → empresa inexistente → `not_found`.

Resposta JSON **somente** três chaves úteis ao cliente: `ok`, `allowed`, `code`.

### 2.4 Smoke na aplicação

| Fluxo | Esperado |
|-------|----------|
| Login aluno com licença ativa, academia liberada | Acesso às rotas que chamam `validateGymSubscription` |
| Aluno tentando contexto de **outra** academia (troca manual de `activeCompany` se aplicável) | Bloqueio / mensagem de acesso |
| Academia `pending_payment` sem PIX confirmado | Negado — código operacional (não `operational_ok`) |
| Painel Master — provision / financeiro / contrato | Inalterado (055–057); não depende do JSON expandido da 058 |
| Console / rede | **Sem** `rpc_not_deployed` em `check_company_operational_access` |

---

## 3. Matriz de autorização (referência)

| Perfil | Pode invocar RPC? |
|--------|-------------------|
| `auth.uid()` NULL | Não — `forbidden` |
| Super Admin (`platform_super_admin`) | Sim |
| `companies.owner_id` | Sim |
| `company_licenses` ativa (student) | Sim |
| `company_memberships` ativa (papéis staff da 059) | Sim |
| Sem vínculo | Não — `forbidden` |

Política comercial detalhada: [`docs/COMMERCIAL_KIND_ACCESS_POLICY.md`](../COMMERCIAL_KIND_ACCESS_POLICY.md).

---

## 4. Testes automatizados (repositório)

| Suíte | Escopo |
|-------|--------|
| `companyOperationalAccessRpcService.test.ts` | Parsing fail-closed no cliente |
| `subscriptionValidationMiddleware.test.ts` | Gate sem segunda leitura `companies` |
| `master035AuthorizationMatrix.test.ts` | 20 cenários de contrato JSON |
| `master033OperationalConsolidation.test.ts` | Política UI (não substitui SQL) |

Comando:

```bash
npm test -- services/__tests__/companyOperationalAccessRpcService.test.ts services/__tests__/subscriptionValidationMiddleware.test.ts services/__tests__/master035AuthorizationMatrix.test.ts
```

**Limitação:** Jest **não** prova RLS/`auth.uid()` no Postgres. Prova final = §2.1–2.3 + smoke §2.4.

---

## 5. Riscos remanescentes (pós-059)

1. **SELECT direto** em `companies` / financeiro no cliente ainda sujeito a RLS existente — fora do escopo da RPC.
2. Papéis staff novos no app devem ser adicionados à whitelist SQL se forem introduzidos.
3. Empresas legadas com `subscription_id` e `current_period_end` NULL permanecem bloqueadas até correção de dados.

---

## 6. Encerramento MASTER-03.x (operacional)

Com §2.1–2.4 **OK**:

- Pacote **MASTER-03 / 03.1 / 03.3 / 03.5** considerado **homologado** no ambiente aplicado.
- **MASTER-04** não está definido neste repositório — aguardar briefing formal antes de nova fase.

---

## 7. Registro de execução (preencher)

### Evidência Hosted colada (2026-12-17)

**§4 — corpo da RPC `check_company_operational_access`:**

| body_omits_commercial_kind | still_checks_subscription_internally | has_period_unknown_code | has_tenant_gate |
|----------------------------|--------------------------------------|-------------------------|-----------------|
| true | true | true | true |

**§6 — V-04:**

| companies_subscription_without_period_end |
|-------------------------------------------|
| 0 |

| Campo | Valor |
|-------|-------|
| Executor apply 055–059 | (humano — sucesso reportado no chat) |
| Data/hora apply | 2026-12-17 |
| Executor homologação SQL §4/§6 | (humano — SQL Editor) |
| Data/hora homologação | 2026-12-17 |
| Executor smoke app | Pendente |
| Resultado final | ☑ Aprovado com ressalvas (smoke UI não registrado) |
| Observações | §1–§3 e §5 recomendados para arquivo de auditoria completa |