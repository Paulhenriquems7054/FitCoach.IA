import {
  companyRequiresExplicitMasterRelease,
  evaluateCompanyOperationalAccess,
  isCompanyPaymentAllowed,
} from '../companyOperationalAccessPolicy';

describe('companyOperationalAccessPolicy', () => {
  const base = {
    status: 'active',
    paymentStatus: 'paid',
    startedAt: '2020-01-01T00:00:00.000Z',
    expiresAt: new Date(Date.now() + 86400000).toISOString(),
    accessGrantedAt: '2024-01-01T00:00:00.000Z',
    platformCommercialKind: 'pending_payment',
    hasConfirmedManualPayment: true,
  };

  it('pending_payment exige liberação explícita', () => {
    const r = evaluateCompanyOperationalAccess({ ...base, accessGrantedAt: null });
    expect(r.allowed).toBe(false);
    expect(r.reason).toMatch(/liberado/i);
  });

  it('PIX confirmado sem liberação', () => {
    const r = evaluateCompanyOperationalAccess({
      ...base,
      accessGrantedAt: null,
      hasConfirmedManualPayment: true,
    });
    expect(r.allowed).toBe(false);
  });

  it('PIX registrado não confirmado', () => {
    const r = evaluateCompanyOperationalAccess({
      ...base,
      paymentStatus: 'pending',
      hasConfirmedManualPayment: false,
    });
    expect(r.allowed).toBe(false);
  });

  it('vigência futura', () => {
    const future = new Date(Date.now() + 5 * 86400000).toISOString();
    const r = evaluateCompanyOperationalAccess({
      ...base,
      startedAt: future,
      platformCommercialKind: 'pilot',
    });
    expect(r.allowed).toBe(false);
    expect(r.reason).toMatch(/iniciou/i);
  });

  it('vigência vencida', () => {
    const r = evaluateCompanyOperationalAccess({
      ...base,
      expiresAt: '2020-01-01T00:00:00.000Z',
      platformCommercialKind: 'pilot',
    });
    expect(r.allowed).toBe(false);
  });

  it('suspensa', () => {
    const r = evaluateCompanyOperationalAccess({
      ...base,
      status: 'suspended',
      platformCommercialKind: 'pilot',
    });
    expect(r.allowed).toBe(false);
  });

  it('pilot sem exigência de PIX confirmado', () => {
    const r = evaluateCompanyOperationalAccess({
      status: 'active',
      paymentStatus: 'active',
      expiresAt: new Date(Date.now() + 86400000).toISOString(),
      platformCommercialKind: 'pilot',
    });
    expect(r.allowed).toBe(true);
  });

  it('isCompanyPaymentAllowed', () => {
    expect(isCompanyPaymentAllowed('paid')).toBe(true);
    expect(isCompanyPaymentAllowed('pending')).toBe(false);
  });

  it('companyRequiresExplicitMasterRelease', () => {
    expect(companyRequiresExplicitMasterRelease('pending_payment')).toBe(true);
    expect(companyRequiresExplicitMasterRelease('pilot')).toBe(false);
  });
});