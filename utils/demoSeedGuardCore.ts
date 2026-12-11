const LOCAL_HOST_PATTERNS = [
  /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?/i,
  /^https?:\/\/.*\.local(:\d+)?/i,
  /:54321\/?$/i,
  /kong:8000/i,
];

export function evaluateDemoSeedAllowed(
  isDev: boolean,
  supabaseUrl: string,
  allowExplicitFlag: boolean
): boolean {
  if (!isDev && !allowExplicitFlag) {
    return false;
  }

  const url = (supabaseUrl || '').trim();
  if (!url) {
    return false;
  }

  try {
    const host = new URL(url).hostname.toLowerCase();
    if (host.endsWith('.supabase.co')) {
      return false;
    }
  } catch {
    return false;
  }

  return LOCAL_HOST_PATTERNS.some((re) => re.test(url));
}

export function demoSeedBlockedMessage(): string {
  return (
    'Seed de usuários demo bloqueado: use apenas Supabase local (localhost/127.0.0.1) ' +
    'com npm run dev, ou defina VITE_ALLOW_DEMO_USER_SEED=true conscientemente em ambiente não produtivo.'
  );
}