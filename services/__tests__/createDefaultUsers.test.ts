/**
 * Fase 021-A.3 — seed demo não deve codificar privilégios (revisão estática).
 */

import * as fs from 'fs';
import * as path from 'path';

describe('createDefaultUsers (021-A.3)', () => {
  const source = fs.readFileSync(
    path.join(__dirname, '..', 'createDefaultUsers.ts'),
    'utf8'
  );

  it('não atribui plan_type developer no seed', () => {
    expect(source).not.toMatch(/plan_type.*developer/);
    expect(source).not.toMatch(/'developer'.*plan/);
  });

  it('não atribui gym_role admin no DEFAULT_USERS', () => {
    expect(source).not.toMatch(/gymRole:\s*'admin'/);
  });

  it('não define limites de voz ilimitados', () => {
    expect(source).not.toMatch(/999999999/);
    expect(source).not.toMatch(/999999/);
  });

  it('não usa upsert direto com campos privilegiados', () => {
    expect(source).not.toContain(".from('users').upsert");
  });
});