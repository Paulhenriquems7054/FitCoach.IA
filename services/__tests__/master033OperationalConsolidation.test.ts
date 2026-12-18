/**
 * MASTER-03.3 — política TS (UI) alinhada aos códigos RPC; PostgreSQL validado só em staging.
 */

import { evaluateCompanyOperationalAccess } from '../companyOperationalAccessPolicy';

describe('MASTER-03.3 policy mirror (unit — not PostgreSQL)', () => {
  const future = new Date(Date.now() + 5 * 86400000).toISOString();
  const past = new Date(Date.now() - 86400000).toISOString();

  it('1–2 pending_payment PIX registrado vs confirmado (TS policy)', () => {
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'pending',
        platformCommercialKind: 'pending_payment',
        hasConfirmedManualPayment: false,
        expiresAt: future,
      }).allowed,
    ).toBe(false);

    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'paid',
        platformCommercialKind: 'pending_payment',
        hasConfirmedManualPayment: true,
        accessGrantedAt: null,
        expiresAt: future,
      }).allowed,
    ).toBe(false);
  });

  it('3 pending_payment liberado', () => {
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'paid',
        platformCommercialKind: 'pending_payment',
        hasConfirmedManualPayment: true,
        accessGrantedAt: past,
        startedAt: past,
        expiresAt: future,
      }).allowed,
    ).toBe(true);
  });

  it('5 access_granted sem PIX confirmado (TS)', () => {
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'paid',
        platformCommercialKind: 'pending_payment',
        hasConfirmedManualPayment: false,
        accessGrantedAt: past,
        expiresAt: future,
      }).allowed,
    ).toBe(false);
  });

  it('6–8 vigência e suspensa', () => {
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'paid',
        startedAt: future,
        platformCommercialKind: 'pilot',
        expiresAt: future,
      }).allowed,
    ).toBe(false);
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'active',
        expiresAt: past,
        platformCommercialKind: 'pilot',
      }).allowed,
    ).toBe(false);
    expect(
      evaluateCompanyOperationalAccess({
        status: 'suspended',
        paymentStatus: 'paid',
        platformCommercialKind: 'pilot',
        expiresAt: future,
      }).allowed,
    ).toBe(false);
  });

  it('9–12 pilot trial courtesy paid_confirmed', () => {
    for (const kind of ['pilot', 'trial', 'courtesy', 'paid_confirmed']) {
      expect(
        evaluateCompanyOperationalAccess({
          status: 'active',
          paymentStatus: kind === 'trial' ? 'trialing' : kind === 'paid_confirmed' ? 'paid' : 'active',
          platformCommercialKind: kind,
          expiresAt: future,
        }).allowed,
      ).toBe(true);
    }
  });

  it('13 legado NULL', () => {
    expect(
      evaluateCompanyOperationalAccess({
        status: 'active',
        paymentStatus: 'paid',
        platformCommercialKind: null,
        expiresAt: future,
      }).allowed,
    ).toBe(true);
  });
});