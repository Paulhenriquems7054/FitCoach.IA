/**
 * FASE 045 — normalização determinística do nome da academia para código de vínculo.
 * Espelha a lógica SQL `normalize_company_name_join_base` (migration 026).
 */

/** Comprimento mínimo aceito por preview/redeem após FASE 045 (antes: 8). */
export const JOIN_CODE_MIN_LENGTH = 6;

/** Comprimento máximo do código persistido. */
export const JOIN_CODE_MAX_LENGTH = 32;

const PT_DIACRITICS = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
const PT_ASCII = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';

/**
 * Remove acentos, espaços e pontuação; mantém apenas A-Z e 0-9 em maiúsculas.
 */
export function normalizeAcademyNameToJoinBase(name: string): string {
  let s = name.trim();
  if (!s) return '';

  for (let i = 0; i < PT_DIACRITICS.length; i++) {
    const ch = PT_DIACRITICS[i];
    const rep = PT_ASCII[i];
    s = s.split(ch).join(rep);
  }

  s = s.normalize('NFD').replace(/\p{M}/gu, '');
  s = s.toUpperCase().replace(/[^A-Z0-9]/g, '');

  if (s.length > JOIN_CODE_MAX_LENGTH) {
    s = s.slice(0, JOIN_CODE_MAX_LENGTH);
  }

  while (s.length > 0 && s.length < JOIN_CODE_MIN_LENGTH && s.length < JOIN_CODE_MAX_LENGTH) {
    s = `${s}0`;
  }

  return s;
}

export function isJoinCodeLengthValid(code: string): boolean {
  const n = code.trim().length;
  return n >= JOIN_CODE_MIN_LENGTH && n <= JOIN_CODE_MAX_LENGTH;
}

/**
 * Gera candidatos para unicidade (base, base2, base3…) — espelha allocate no Postgres.
 */
export function buildJoinCodeCandidates(base: string, maxAttempts = 1000): string[] {
  const out: string[] = [];
  if (!base) return out;
  out.push(base);
  for (let n = 2; n <= maxAttempts; n++) {
    const suffix = String(n);
    const trimmed =
      base.length + suffix.length > JOIN_CODE_MAX_LENGTH
        ? base.slice(0, JOIN_CODE_MAX_LENGTH - suffix.length)
        : base;
    out.push(`${trimmed}${suffix}`);
  }
  return out;
}