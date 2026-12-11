import { ByokError, BYOK_NOT_CONFIGURED, isByokNotConfigured, byokSetupMessage } from '../byokErrors';

describe('byokErrors', () => {
  it('identifica BYOK_NOT_CONFIGURED', () => {
    expect(isByokNotConfigured(new ByokError(BYOK_NOT_CONFIGURED, byokSetupMessage()))).toBe(true);
    expect(isByokNotConfigured({ code: BYOK_NOT_CONFIGURED })).toBe(true);
    expect(isByokNotConfigured(new Error('other'))).toBe(false);
  });
});