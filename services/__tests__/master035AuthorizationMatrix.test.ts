/**
 * MASTER-03.5 — matriz conceitual (unit). Segurança SQL: pendente execução PostgreSQL real.
 *
 * Cenários 1–20 mapeados para contrato RPC esperado após migration 059.
 */

type Scenario = {
  id: number;
  name: string;
  rpc: { ok: boolean; allowed: boolean; code: string };
  expectAllowed: boolean;
};

const SCENARIOS: Scenario[] = [
  { id: 1, name: 'Aluno A consulta A liberada', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 2, name: 'Aluno A consulta B', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 3, name: 'Professor A consulta A', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 4, name: 'Staff sem role permitido', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 5, name: 'Sem vínculo', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 6, name: 'Não autenticado', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 7, name: 'Super Admin', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 8, name: 'Super Admin sem papel', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 9, name: 'Empresa inexistente (super)', rpc: { ok: false, allowed: false, code: 'not_found' }, expectAllowed: false },
  { id: 10, name: 'Existente sem auth', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
  { id: 11, name: 'Suspensa', rpc: { ok: true, allowed: false, code: 'company_inactive' }, expectAllowed: false },
  { id: 12, name: 'Operacional OK', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 13, name: 'RPC ausente', rpc: { ok: false, allowed: false, code: 'rpc_not_deployed' }, expectAllowed: false },
  { id: 14, name: 'Resposta incompleta', rpc: { ok: true, allowed: false, code: 'check_failed' }, expectAllowed: false },
  { id: 15, name: 'Erro banco', rpc: { ok: false, allowed: false, code: 'check_failed' }, expectAllowed: false },
  { id: 16, name: 'Assinatura futura', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 17, name: 'Assinatura vencida', rpc: { ok: true, allowed: false, code: 'subscription_expired' }, expectAllowed: false },
  { id: 18, name: 'current_period_end nulo', rpc: { ok: true, allowed: false, code: 'subscription_period_unknown' }, expectAllowed: false },
  { id: 19, name: 'Sem subscription_id', rpc: { ok: true, allowed: true, code: 'operational_ok' }, expectAllowed: true },
  { id: 20, name: 'Enumeração', rpc: { ok: false, allowed: false, code: 'forbidden' }, expectAllowed: false },
];

describe('MASTER-03.5 authorization matrix (contract)', () => {
  it.each(SCENARIOS)('#$id $name', ({ rpc, expectAllowed }) => {
    const clientAllowed = rpc.ok === true && rpc.allowed === true && rpc.code === 'operational_ok';
    expect(clientAllowed).toBe(expectAllowed);
  });
});