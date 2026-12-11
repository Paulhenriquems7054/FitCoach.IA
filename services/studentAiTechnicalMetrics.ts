/**
 * Métricas técnicas em memória (sem débito comercial, sem RPC).
 * Fase IA-A.1 — observabilidade local de testes e debug.
 */

type Row = { userId: string; feature: string; at: number };

const buffer: Row[] = [];
const MAX = 500;

export function recordStudentAiTechnicalRequest(userId: string, feature: string): void {
  buffer.push({ userId, feature, at: Date.now() });
  if (buffer.length > MAX) buffer.shift();
}

export function getStudentAiTechnicalMetricsSnapshot(): readonly Row[] {
  return [...buffer];
}

export function resetStudentAiTechnicalMetricsForTests(): void {
  buffer.length = 0;
}