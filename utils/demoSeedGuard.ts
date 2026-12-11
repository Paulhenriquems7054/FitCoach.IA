import { demoSeedBlockedMessage, evaluateDemoSeedAllowed } from './demoSeedGuardCore';

export { evaluateDemoSeedAllowed, demoSeedBlockedMessage };

export function isDemoSeedEnvironmentAllowed(): boolean {
  return evaluateDemoSeedAllowed(
    Boolean(import.meta.env.DEV),
    String(import.meta.env.VITE_SUPABASE_URL || ''),
    import.meta.env.VITE_ALLOW_DEMO_USER_SEED === 'true'
  );
}