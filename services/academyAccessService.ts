/**
 * Consulta segura de acesso academia — RPC get_student_academy_access (014).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import {
  parseStudentAcademyAccessPayload,
  type StudentAcademyAccessPayload,
} from './types/studentAcademyAccess';

export async function fetchStudentAcademyAccess(): Promise<StudentAcademyAccessPayload | null> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('get_student_academy_access');

  if (error) {
    logger.error('Erro RPC get_student_academy_access', 'academyAccessService', error);
    return null;
  }

  return parseStudentAcademyAccessPayload(data);
}
