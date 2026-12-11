import { verifyStripeWebhookSignature } from '../../utils/stripeWebhookVerify';
import { assertNoClientPaidActivation, BillingClientForbiddenError } from '../billingSecurity';

describe('Stripe webhook signature', () => {
  const secret = 'whsec_test_secret';
  const body = '{"id":"evt_1","type":"checkout.session.completed"}';
  const fixedNow = 1_700_000_000;

  function signPayload(timestamp: number, payload: string): string {
    const crypto = require('crypto') as typeof import('crypto');
    const signed = `${timestamp}.${payload}`;
    const v1 = crypto.createHmac('sha256', secret).update(signed, 'utf8').digest('hex');
    return `t=${timestamp},v1=${v1}`;
  }

  it('aceita assinatura válida', () => {
    const header = signPayload(fixedNow, body);
    const result = verifyStripeWebhookSignature(body, header, secret, 300, fixedNow);
    expect(result.ok).toBe(true);
  });

  it('rejeita sem header', () => {
    const result = verifyStripeWebhookSignature(body, null, secret, 300, fixedNow);
    expect(result).toEqual({ ok: false, reason: 'missing_signature_header' });
  });

  it('rejeita assinatura inválida', () => {
    const header = `t=${fixedNow},v1=deadbeef`;
    const result = verifyStripeWebhookSignature(body, header, secret, 300, fixedNow);
    expect(result.ok).toBe(false);
    expect(result).toHaveProperty('reason', 'signature_mismatch');
  });

  it('rejeita timestamp fora da tolerância', () => {
    const oldTs = fixedNow - 400;
    const header = signPayload(oldTs, body);
    const result = verifyStripeWebhookSignature(body, header, secret, 300, fixedNow);
    expect(result).toEqual({ ok: false, reason: 'timestamp_out_of_tolerance' });
  });
});

describe('billingSecurity client guard', () => {
  const originalWindow = global.window;

  afterEach(() => {
    if (originalWindow) {
      (global as unknown as { window: Window }).window = originalWindow;
    } else {
      // @ts-expect-error test cleanup
      delete global.window;
    }
  });

  it('bloqueia ativação paga no browser', () => {
    (global as unknown as { window: object }).window = {};
    expect(() => assertNoClientPaidActivation('test')).toThrow(BillingClientForbiddenError);
  });
});
