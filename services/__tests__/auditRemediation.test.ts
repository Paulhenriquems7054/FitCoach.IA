jest.mock('../supabaseService', () => ({
  getSupabaseClient: jest.fn(() => ({
    auth: { getUser: jest.fn() },
    rpc: jest.fn(),
    from: jest.fn(),
  })),
}));

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { BILLING_PROTECTED_USER_COLUMNS } from '../../utils/billingProtectedUserColumns';
import {
  isCaktoPaidEvent,
  resolveCaktoIdempotencyKey,
  resolveCaktoTransactionId,
  validateCaktoB2CAmount,
} from '../../utils/caktoWebhookBilling';
import { assertNoClientPaidActivation, BillingClientForbiddenError } from '../billingSecurity';
import { processarRecargaPaga } from '../recargaService';

describe('Migration 012 — colunas protegidas', () => {
  it('inclui saldos de voz e boost', () => {
    expect(BILLING_PROTECTED_USER_COLUMNS).toEqual(
      expect.arrayContaining([
        'voice_balance_upsell',
        'boost_minutes_balance',
        'boost_expires_at',
        'saldo_voz_extra',
        'plan_type',
        'subscription_status',
      ])
    );
  });
});

describe('Cakto idempotência e pagamento', () => {
  it('resolve transactionId do payload', () => {
    const body = { data: { transaction_id: 'tx_abc' } };
    expect(resolveCaktoTransactionId(body)).toBe('tx_abc');
  });

  it('idempotency key vazia sem txn nem evento', () => {
    expect(resolveCaktoIdempotencyKey({ data: {} }, '', 'checkout1')).toBe('');
  });

  it('rejeita evento não pago', () => {
    expect(isCaktoPaidEvent('payment.pending')).toBe(false);
    expect(isCaktoPaidEvent('payment.completed')).toBe(true);
  });

  it('webhook repetido — mesma txn gera mesma chave', () => {
    const body = { data: { transaction_id: 'same' } };
    expect(resolveCaktoIdempotencyKey(body, 'same', 'ck')).toBe('txn:same');
  });

  it('sem transactionId estável não deve conceder (chave vazia)', () => {
    expect(resolveCaktoIdempotencyKey({ data: { amount: 10 } }, '', 'ck')).toBe('');
  });

  it('valor abaixo do plano é rejeitado', () => {
    const r = validateCaktoB2CAmount(50, 'monthly', 99.9, null);
    expect(r.ok).toBe(false);
    expect(r.reason).toBe('amount_below_plan');
  });

  it('valor adequado é aceito', () => {
    expect(validateCaktoB2CAmount(99.9, 'monthly', 99.9, null).ok).toBe(true);
  });

  it('pagamento pendente / zero inválido', () => {
    expect(validateCaktoB2CAmount(0, 'monthly', 10, null).ok).toBe(false);
  });
});

describe('RPC legada no cliente', () => {
  afterEach(() => {
    // @ts-expect-error cleanup
    delete global.window;
  });

  it('processarRecargaPaga bloqueado no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(processarRecargaPaga('id', 'tx')).rejects.toThrow(BillingClientForbiddenError);
  });

  it('assertNoClientPaidActivation em campo crítico', () => {
    (global as unknown as { window: object }).window = {};
    expect(() => assertNoClientPaidActivation('voice_balance')).toThrow(BillingClientForbiddenError);
  });
});
