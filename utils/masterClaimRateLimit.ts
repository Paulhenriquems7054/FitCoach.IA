/**
 * FASE 046.4 — modelo de janela do rate limit master (espelho lógico do SQL).
 */

export const MASTER_CLAIM_GLOBAL_MAX = 15;
export const MASTER_CLAIM_COMPANY_MAX = 8;
export const MASTER_CLAIM_WINDOW_MS = 15 * 60 * 1000;

export type AttemptRow = {
  createdAtMs: number;
  companyId?: string | null;
  id?: string;
};

function inWindow(createdAtMs: number, nowMs: number): boolean {
  return createdAtMs > nowMs - MASTER_CLAIM_WINDOW_MS;
}

export function countGlobalAttempts(
  rows: AttemptRow[],
  nowMs: number,
  excludeId?: string,
): number {
  return rows.filter(
    (r) =>
      inWindow(r.createdAtMs, nowMs) &&
      (!excludeId || r.id !== excludeId),
  ).length;
}

export function countCompanyAttempts(
  rows: AttemptRow[],
  companyId: string,
  nowMs: number,
  excludeId?: string,
): number {
  return rows.filter(
    (r) =>
      r.companyId === companyId &&
      inWindow(r.createdAtMs, nowMs) &&
      (!excludeId || r.id !== excludeId),
  ).length;
}

/** Simula reserva serializada (uma tentativa por vez por usuário). */
export function reserveAttemptSlot(
  rows: AttemptRow[],
  nowMs: number,
  opts?: { companyId?: string | null; excludeId?: string },
): 'ok' | 'rate_limited' {
  const global = countGlobalAttempts(rows, nowMs, opts?.excludeId);
  if (global >= MASTER_CLAIM_GLOBAL_MAX) {
    return 'rate_limited';
  }
  if (opts?.companyId) {
    const company = countCompanyAttempts(
      rows,
      opts.companyId,
      nowMs,
      opts?.excludeId,
    );
    if (company >= MASTER_CLAIM_COMPANY_MAX) {
      return 'rate_limited';
    }
  }
  return 'ok';
}

/** Duas reservas concorrentes serializadas não devem ultrapassar o limite. */
export function simulateConcurrentReservations(
  initialRows: AttemptRow[],
  nowMs: number,
  batchSize: number,
): { rows: AttemptRow[]; limited: number } {
  const rows = [...initialRows];
  let limited = 0;
  for (let i = 0; i < batchSize; i += 1) {
    if (reserveAttemptSlot(rows, nowMs) === 'rate_limited') {
      limited += 1;
      rows.push({ createdAtMs: nowMs, companyId: null, id: `lim-${i}` });
      continue;
    }
    rows.push({
      createdAtMs: nowMs,
      companyId: null,
      id: `att-${i}`,
    });
  }
  return { rows, limited };
}

export function purgeEligibleIds(
  rows: AttemptRow[],
  nowMs: number,
  olderThanDays: number,
  safetyMarginMinutes: number,
): string[] {
  const ageCutoff = nowMs - olderThanDays * 24 * 60 * 60 * 1000;
  const activeFloor = nowMs - safetyMarginMinutes * 60 * 1000;
  return rows
    .filter((r) => r.createdAtMs < ageCutoff && r.createdAtMs < activeFloor)
    .map((r) => r.id ?? '');
}