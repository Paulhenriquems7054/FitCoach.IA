/**
 * FASE 042 — garante ausência de serviços promocionais no runtime do frontend.
 */
import * as fs from 'fs';
import * as path from 'path';

const repoRoot = path.join(__dirname, '..', '..');

const removedPaths = [
  'services/couponService.ts',
  'services/promotionService.ts',
  'services/promotionalCodeService.ts',
  'pages/ActivationScreen.tsx',
  'components/InviteCodeEntry.tsx',
];

describe('FASE 042 — remoção promocional frontend', () => {
  it.each(removedPaths)('arquivo removido: %s', (rel) => {
    expect(fs.existsSync(path.join(repoRoot, rel))).toBe(false);
  });

  it('LoginPage não importa couponService', () => {
    const src = fs.readFileSync(path.join(repoRoot, 'pages/LoginPage.tsx'), 'utf8');
    expect(src).not.toMatch(/couponService/);
    expect(src).not.toMatch(/preview_coupon_code|validate_and_apply_coupon/);
  });

  it('App.tsx não carrega ActivationScreen; #/activation redireciona para academy-join', () => {
    const src = fs.readFileSync(path.join(repoRoot, 'App.tsx'), 'utf8');
    expect(src).not.toMatch(/ActivationScreen/);
    expect(src).toMatch(/case '\/activation'/);
    expect(src).toMatch(/AcademyJoinPage/);
  });
});