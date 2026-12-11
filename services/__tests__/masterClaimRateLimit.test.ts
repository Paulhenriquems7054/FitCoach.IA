import {
  MASTER_CLAIM_COMPANY_MAX,
  MASTER_CLAIM_GLOBAL_MAX,
  countCompanyAttempts,
  countGlobalAttempts,
  purgeEligibleIds,
  reserveAttemptSlot,
  simulateConcurrentReservations,
} from '../../utils/masterClaimRateLimit';

describe('masterClaimRateLimit (046.4)', () => {
  const now = Date.now();

  it('bloqueia acima de 15 tentativas na janela global', () => {
    const rows = Array.from({ length: 15 }, (_, i) => ({
      createdAtMs: now - i * 1000,
      companyId: null,
      id: `g-${i}`,
    }));
    expect(countGlobalAttempts(rows, now)).toBe(15);
    expect(reserveAttemptSlot(rows, now)).toBe('rate_limited');
  });

  it('bloqueia acima de 8 tentativas por academia', () => {
    const rows = Array.from({ length: 8 }, (_, i) => ({
      createdAtMs: now - i * 500,
      companyId: 'comp-x',
      id: `c-${i}`,
    }));
    expect(countCompanyAttempts(rows, 'comp-x', now)).toBe(8);
    expect(reserveAttemptSlot(rows, now, { companyId: 'comp-x' })).toBe(
      'rate_limited',
    );
  });

  it('simulação concorrente serializada: não ultrapassa 15 slots úteis', () => {
    const initial = Array.from({ length: 14 }, (_, i) => ({
      createdAtMs: now - 60000 - i,
      id: `base-${i}`,
    }));
    const { rows, limited } = simulateConcurrentReservations(initial, now, 4);
    const slotsUsed = rows.filter((r) => !String(r.id).startsWith('lim-')).length;
    expect(slotsUsed).toBeLessThanOrEqual(MASTER_CLAIM_GLOBAL_MAX);
    expect(limited).toBeGreaterThanOrEqual(1);
  });

  it('alternância de company_id ainda respeita teto global', () => {
    const rows: { createdAtMs: number; companyId: string | null; id: string }[] =
      [];
    for (let i = 0; i < 20; i += 1) {
      const slot = reserveAttemptSlot(rows, now, {
        companyId: i % 2 === 0 ? 'a' : 'b',
      });
      if (slot === 'ok') {
        rows.push({
          createdAtMs: now,
          companyId: i % 2 === 0 ? 'a' : 'b',
          id: `alt-${i}`,
        });
      }
    }
    expect(rows.length).toBe(MASTER_CLAIM_GLOBAL_MAX);
  });

  it('purge não remove registros na janela ativa', () => {
    const recent = {
      createdAtMs: now - 5 * 60 * 1000,
      id: 'recent',
    };
    const old = {
      createdAtMs: now - 100 * 24 * 60 * 60 * 1000,
      id: 'old',
    };
    const purged = purgeEligibleIds([recent, old], now, 90, 20);
    expect(purged).toContain('old');
    expect(purged).not.toContain('recent');
  });

  it('exclui attempt atual da contagem por empresa (exclusão)', () => {
    const rows = Array.from({ length: 7 }, (_, i) => ({
      createdAtMs: now - i,
      companyId: 'c1',
      id: `x-${i}`,
    }));
    expect(
      reserveAttemptSlot(rows, now, {
        companyId: 'c1',
        excludeId: 'pending-1',
      }),
    ).toBe('ok');
    expect(countCompanyAttempts(rows, 'c1', now)).toBe(7);
    expect(countCompanyAttempts(rows, 'c1', now)).toBeLessThan(
      MASTER_CLAIM_COMPANY_MAX,
    );
  });
});