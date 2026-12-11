/**
 * Helpers para distinguir código compartilhado de academia (join) de outros códigos.
 */

const JOIN_CODE_PREFIX = /^FC-/i;

export function isSharedJoinCode(code: string): boolean {
  const trimmed = code.trim();
  return trimmed.length >= 8 && JOIN_CODE_PREFIX.test(trimmed);
}

export function isLikelyAcademyMasterCode(code: string): boolean {
  const u = code.trim().toUpperCase();
  return u.length >= 4 && !JOIN_CODE_PREFIX.test(u) && !u.startsWith('CUPOM');
}