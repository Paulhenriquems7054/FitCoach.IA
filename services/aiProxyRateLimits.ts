/**
 * Espelho dos limites em migration 031 / ai_proxy_limits.ts (Edge).
 * Manter sincronizado ao alterar `_ai_proxy_rate_limit_for_operation`.
 */

export const AI_PROXY_RATE_LIMITS_PER_MINUTE: Record<string, number> = {
  text: 60,
  vision: 20,
  image_edit: 20,
  grounded: 15,
  maps: 15,
  tts: 10,
  moderate: 40,
  video: 3,
  byok_upsert: 12,
  byok_validate: 20,
  __global__: 120,
};

export const AI_PROXY_MAX_CONCURRENT_PER_USER = 3;