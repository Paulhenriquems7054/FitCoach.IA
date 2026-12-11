import { evaluateDemoSeedAllowed } from '../../utils/demoSeedGuardCore';

describe('demoSeedGuard', () => {
  it('bloqueia URL supabase.co fora de DEV', () => {
    expect(evaluateDemoSeedAllowed(false, 'https://abcd.supabase.co', false)).toBe(false);
  });

  it('permite localhost em DEV', () => {
    expect(evaluateDemoSeedAllowed(true, 'http://127.0.0.1:54321', false)).toBe(true);
  });
});