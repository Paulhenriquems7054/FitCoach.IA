/**
 * IA-A.2.6 — regressão perfil, gates e contratos SQL (estático + mocks).
 */

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: (...args: unknown[]) => mockRpc(...args),
  }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import * as fs from 'fs';
import * as path from 'path';
import { isCoachUiVisible, isEligibleStudentForIndividualAi } from '../studentAiProfile';
import { assertStudentAiIndividualAccessRpc } from '../studentAiConsentService';
import { mapBackendAccessCodeToPolicyError } from '../studentAiAccessCodes';

const student = {
  id: 'a',
  tenantRole: 'student',
  gymRole: 'student',
  role: 'user' as const,
};

describe('studentAiProfile — matriz IA-A.2.6', () => {
  it('aluno elegível', () => {
    expect(isEligibleStudentForIndividualAi(student as any)).toBe(true);
  });
  it('aluno + developer (role SaaS)', () => {
    expect(isEligibleStudentForIndividualAi({ ...student, role: 'developer' } as any)).toBe(false);
  });
  it('aluno + platform developer', () => {
    expect(
      isEligibleStudentForIndividualAi(student as any, { platformDeveloper: true }),
    ).toBe(false);
  });
  it('aluno + Super Admin plataforma', () => {
    expect(
      isEligibleStudentForIndividualAi(student as any, { platformSuperAdmin: true }),
    ).toBe(false);
  });
  it('aluno + professor (trainer)', () => {
    expect(
      isEligibleStudentForIndividualAi({ ...student, gymRole: 'trainer' } as any),
    ).toBe(false);
  });
  it('aluno + admin academia (tenant)', () => {
    expect(
      isEligibleStudentForIndividualAi({ ...student, tenantRole: 'admin_academy' } as any),
    ).toBe(false);
  });
  it('personal trainer', () => {
    expect(
      isEligibleStudentForIndividualAi({
        id: 'p',
        tenantRole: 'personal_trainer',
        gymRole: 'student',
      } as any),
    ).toBe(false);
  });
  it('recepção', () => {
    expect(
      isEligibleStudentForIndividualAi({ id: 'r', gymRole: 'receptionist' } as any),
    ).toBe(false);
  });
  it('access_blocked', () => {
    expect(
      isEligibleStudentForIndividualAi({ ...student, accessBlocked: true } as any),
    ).toBe(false);
  });
  it('B2C role user sem tenant/gym — elegível ao coach (BYOK no servidor)', () => {
    expect(
      isEligibleStudentForIndividualAi({
        id: 'b',
        role: 'user',
        tenantRole: null,
        gymRole: undefined,
      } as any),
    ).toBe(true);
  });
  it('coach FAB: B2C role user sem tenant/gym', () => {
    expect(
      isCoachUiVisible({ id: 'b', role: 'user', tenantRole: null, gymRole: undefined } as any),
    ).toBe(true);
  });
  it('coach FAB: aluno academia com gymId mas tenant ainda null', () => {
    expect(
      isCoachUiVisible({
        id: 'g',
        role: 'user',
        gymId: 'co-1',
        tenantRole: null,
        gymRole: undefined,
      } as any),
    ).toBe(true);
  });
  it('coach FAB: admin academia oculto', () => {
    expect(
      isCoachUiVisible({
        id: 'adm',
        tenantRole: 'admin_academy',
        gymRole: 'admin',
        role: 'user',
      } as any),
    ).toBe(false);
  });
});

describe('migration 060 — gate alinhado ao studentAiProfile.ts', () => {
  const sqlPath = path.join(
    process.cwd(),
    'supabase',
    'migrations',
    '060_ia_byok_profile_gate_align_student_ai_profile.sql',
  );

  it('existe e contém ramos B2C e licença aluno', () => {
    const sql = fs.readFileSync(sqlPath, 'utf8');
    expect(sql).toContain("v_saas_role = 'user'");
    expect(sql).toContain('company_licenses');
    expect(sql).toContain('student_academy_links');
  });
});

describe('migration 051 — contratos esperados (arquivo local)', () => {
  const sqlPath = path.join(
    process.cwd(),
    'supabase',
    'migrations',
    '051_ia_a26_byok_rate_profile_gate_fix.sql',
  );

  it('existe e contém correções P1/P2', () => {
    const sql = fs.readFileSync(sqlPath, 'utf8');
    expect(sql).toContain('byok_upsert');
    expect(sql).toContain('byok_validate');
    expect(sql).toContain('v_byok := v_op IN');
    const consumeBody = sql.slice(sql.indexOf('CREATE OR REPLACE FUNCTION public.ai_proxy_rate_limit_consume'));
    const byokEarlyExit = consumeBody.match(
      /IF v_byok THEN[\s\S]*?RETURN jsonb_build_object\('allowed', true, 'operation', v_op\);\s*END IF;/,
    )?.[0];
    expect(byokEarlyExit).toBeDefined();
    expect(byokEarlyExit).not.toContain('ai_proxy_inflight');
    expect(sql).toContain('assert_student_ai_individual_profile_only');
    expect(sql).toMatch(
      /REVOKE ALL ON FUNCTION public\._student_ai_individual_profile_gate\(UUID\) FROM authenticated/,
    );
    expect(sql).toContain("v_saas_role = 'developer'");
  });
});

describe('assertStudentAiIndividualAccessRpc — fail-closed', () => {
  beforeEach(() => {
    mockRpc.mockReset();
  });

  it('erro RPC vira AI_AUTHORIZATION_UNAVAILABLE', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'down' } });
    await expect(assertStudentAiIndividualAccessRpc(true)).rejects.toMatchObject({
      code: mapBackendAccessCodeToPolicyError('AI_AUTHORIZATION_UNAVAILABLE').code,
    });
  });

  it('allowed false propaga código do backend', async () => {
    mockRpc.mockResolvedValue({
      data: { allowed: false, code: 'AI_OPT_IN_REQUIRED' },
      error: null,
    });
    await expect(assertStudentAiIndividualAccessRpc(true)).rejects.toMatchObject({
      code: 'STUDENT_AI_NOT_OPTED_IN',
    });
  });
});