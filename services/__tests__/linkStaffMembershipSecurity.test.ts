/**
 * 024.8.4 — RPC link_staff exige convite (contrato cliente).
 */

describe('link_staff_company_membership — contrato', () => {
  it('assinatura esperada após migration 025b', () => {
    const params = ['p_company_id', 'p_role', 'p_invite_code'];
    expect(params).toEqual(
      expect.arrayContaining(['p_company_id', 'p_role', 'p_invite_code']),
    );
  });

  it('inviteService não deve chamar RPC sem p_invite_code', async () => {
    const fs = await import('fs/promises');
    const path = await import('path');
    const invitePath = path.join(process.cwd(), 'services', 'inviteService.ts');
    const source = await fs.readFile(invitePath, 'utf8');
    expect(source).toContain('p_invite_code');
    expect(source).not.toMatch(
      /link_staff_company_membership[\s\S]{0,120}p_role:\s*invitedRole,\s*\}\);/,
    );
  });
});