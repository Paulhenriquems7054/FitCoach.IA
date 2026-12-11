import { isSharedJoinCode } from '../../utils/joinCodeUtils';

describe('joinCodeUtils', () => {
  it('detecta prefixo FC- como join code', () => {
    expect(isSharedJoinCode('FC-ABCDEF0123')).toBe(true);
    expect(isSharedJoinCode('  fc-abcdef01  ')).toBe(true);
  });

  it('rejeita cupons e códigos curtos', () => {
    expect(isSharedJoinCode('CUPOM10')).toBe(false);
    expect(isSharedJoinCode('FC-')).toBe(false);
    expect(isSharedJoinCode('MASTER-ABC')).toBe(false);
  });
});