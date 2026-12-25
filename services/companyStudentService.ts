/**
 * Listagem de alunos por company (fonte Supabase — não IndexedDB).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import type { User } from '../types';
import { Goal } from '../types';

function mapRpcStudentRows(profiles: Array<Record<string, unknown>>): User[] {
  return profiles.map((p) => ({
    id: p.id as string,
    nome: (p.nome as string) || (p.username as string) || '',
    username: (p.username as string) || '',
    idade: 0,
    genero: 'Masculino',
    peso: 0,
    altura: 0,
    objetivo: Goal.PERDER_PESO,
    points: 0,
    disciplineScore: 0,
    completedChallengeIds: [],
    isAnonymized: false,
    weightHistory: [],
    role: 'user',
    subscription: 'free',
    gymId: (p.gym_id as string) || undefined,
    gymRole: (p.gym_role as string) || 'student',
    academyId: (p.academy_id as string) || undefined,
  }));
}

async function listCompanyStudentsViaRpc(companyId: string): Promise<User[] | null> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('list_company_students_for_staff', {
    p_company_id: companyId,
  });
  if (error) {
    const code = error.code ?? '';
    const msg = (error.message ?? '').toLowerCase();
    if (
      code === 'PGRST202' ||
      code === '42883' ||
      msg.includes('could not find the function') ||
      msg.includes('not found')
    ) {
      return null;
    }
    logger.warn('listCompanyStudents RPC', 'companyStudentService', error);
    return null;
  }
  if (!data?.ok) {
    if (data?.error === 'forbidden') {
      logger.warn(
        `listCompanyStudents RPC: sem permissão em ${companyId}`,
        'companyStudentService',
      );
    }
    return [];
  }
  const rows = (data.students as Array<Record<string, unknown>>) || [];
  return mapRpcStudentRows(rows);
}

export async function listCompanyStudents(
  companyId: string,
): Promise<User[]> {
  try {
    const { getUserCompanyLinks, canAccessCompanyAsStaff } = await import(
      './userCompanyLinksService'
    );
    const { getPlatformAuthorizationContext, isCompanyAdminFromContext } =
      await import('./platformAuthorizationService');

    const ctx = await getPlatformAuthorizationContext();
    if (!ctx.isPlatformSuperAdmin) {
      const { ok, links } = await getUserCompanyLinks();
      if (!ok) {
        logger.warn('listCompanyStudents: vínculos indisponíveis', 'companyStudentService');
        return [];
      }
      const staffOk =
        canAccessCompanyAsStaff(links, companyId) ||
        isCompanyAdminFromContext(ctx, companyId);
      if (!staffOk) {
        logger.warn(
          `listCompanyStudents: sem permissão staff em ${companyId}`,
          'companyStudentService',
        );
        return [];
      }
    }

    const viaRpc = await listCompanyStudentsViaRpc(companyId);
    if (viaRpc !== null) {
      return viaRpc;
    }

    const supabase = getSupabaseClient();
    const { data: licenses, error: licErr } = await supabase
      .from('company_licenses')
      .select('user_id, seat_role, status')
      .eq('company_id', companyId)
      .eq('status', 'active');

    if (licErr) {
      logger.warn('listCompanyStudents licenses', 'companyStudentService', licErr);
      return [];
    }

    const studentIds = (licenses ?? [])
      .filter((l) => {
        const sr = (l as { seat_role?: string }).seat_role;
        return !sr || sr === 'student';
      })
      .map((l) => (l as { user_id: string }).user_id);

    if (studentIds.length === 0) {
      return [];
    }

    const { data: profiles, error: profErr } = await supabase
      .from('users')
      .select('id, nome, username, gym_id, gym_role, tenant_role, academy_id')
      .in('id', studentIds);

    if (profErr || !profiles) {
      logger.warn('listCompanyStudents profiles', 'companyStudentService', profErr);
      return [];
    }

    return mapRpcStudentRows(profiles as Array<Record<string, unknown>>);
  } catch (e) {
    logger.error('listCompanyStudents', 'companyStudentService', e);
    return [];
  }
}