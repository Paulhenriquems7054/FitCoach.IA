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

import { assertNoClientPaidActivation, BillingClientForbiddenError } from '../billingSecurity';
import { applyRecharge, processPendingRecharges } from '../rechargeService';
import { createB2BCode, expireB2BCode } from '../b2bCodeService';
import { processPaymentConfirmation } from '../paymentService';

describe('Fase 1 — lacunas (cliente)', () => {
  const originalWindow = global.window;

  afterEach(() => {
    if (originalWindow) {
      (global as unknown as { window: Window }).window = originalWindow;
    } else {
      // @ts-expect-error cleanup
      delete global.window;
    }
  });

  it('bloqueia applyRecharge no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(applyRecharge('user', 'turbo')).rejects.toThrow(/webhook ou RPC/);
  });

  it('bloqueia processPendingRecharges no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(processPendingRecharges('user')).rejects.toThrow(/webhook ou RPC/);
  });

  it('bloqueia createB2BCode no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(
      createB2BCode('p', 'b', 'Biz', 'personal_team_5', 5)
    ).rejects.toThrow(BillingClientForbiddenError);
  });

  it('bloqueia expireB2BCode no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(expireB2BCode('id')).rejects.toThrow(BillingClientForbiddenError);
  });

  it('processPaymentConfirmation não roda no browser', async () => {
    (global as unknown as { window: object }).window = {};
    await expect(processPaymentConfirmation('x', 'paid')).rejects.toThrow(BillingClientForbiddenError);
  });

});
