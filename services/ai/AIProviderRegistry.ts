/**
 * Fase IA-A.5.3 — registry explícito de providers (sem fallback automático).
 */

import type { AIProvider } from './AIProvider';
import { AI_PROVIDER_NOT_ENABLED, AI_PROVIDER_NOT_FOUND, AIProviderError } from './errors';
import type { AIProviderId } from './types';
import { geminiBYOKProvider } from './providers/GeminiBYOKProvider';

type RegistryEntry = {
  provider: AIProvider;
  enabled: boolean;
};

const entries = new Map<AIProviderId, RegistryEntry>();

function bootstrap(): void {
  if (entries.size > 0) return;
  registerAIProvider(geminiBYOKProvider, { enabled: true });
}

export function registerAIProvider(
  provider: AIProvider,
  config: { enabled: boolean },
): void {
  entries.set(provider.id, { provider, enabled: config.enabled });
}

export function setAIProviderEnabled(providerId: AIProviderId, enabled: boolean): void {
  const entry = entries.get(providerId);
  if (entry) {
    entry.enabled = enabled;
  }
}

/** Testes: limpar registry customizado. */
export function resetAIProviderRegistryForTests(): void {
  entries.clear();
}

export function getRegisteredAIProviderIds(): AIProviderId[] {
  bootstrap();
  return [...entries.keys()];
}

export function resolveAIProvider(providerId: AIProviderId): AIProvider {
  bootstrap();
  const entry = entries.get(providerId);
  if (!entry) {
    throw new AIProviderError(
      AI_PROVIDER_NOT_FOUND,
      `Provider de IA não registrado: ${providerId}`,
    );
  }
  if (!entry.enabled) {
    throw new AIProviderError(
      AI_PROVIDER_NOT_ENABLED,
      `Provider de IA não habilitado: ${providerId}`,
    );
  }
  return entry.provider;
}

export async function isAIProviderAvailable(providerId: AIProviderId): Promise<boolean> {
  bootstrap();
  const entry = entries.get(providerId);
  if (!entry?.enabled) return false;
  try {
    return await entry.provider.isAvailable();
  } catch {
    return false;
  }
}