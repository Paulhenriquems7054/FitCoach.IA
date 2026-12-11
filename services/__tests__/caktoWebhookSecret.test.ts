import { timingSafeEqualUtf8, verifyCaktoWebhookSecret } from '../../utils/caktoWebhookSecret';

describe('Cakto webhook secret compare', () => {
  it('aceita segredo correto', () => {
    expect(verifyCaktoWebhookSecret('abc', 'abc')).toBe(true);
  });

  it('rejeita segredo incorreto', () => {
    expect(verifyCaktoWebhookSecret('abc', 'abd')).toBe(false);
    expect(verifyCaktoWebhookSecret('abc', 'abcd')).toBe(false);
    expect(verifyCaktoWebhookSecret(null, 'abc')).toBe(false);
  });

  it('timingSafeEqualUtf8 é simétrico', () => {
    expect(timingSafeEqualUtf8('x', 'x')).toBe(true);
    expect(timingSafeEqualUtf8('x', 'y')).toBe(false);
  });
});
