const APP_URL = Deno.env.get('APP_URL') || '';

const LOCAL_ORIGIN_RE = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i;

function normalizeOrigin(value: string): string {
  return value.replace(/\/$/, '');
}

/**
 * CORS para browser: reflete Origin do localhost e APP_URL; evita bloquear dev local.
 */
export function getCorsHeaders(req?: Request): Record<string, string> {
  const requestOrigin = req?.headers.get('Origin') ?? '';
  const app = APP_URL ? normalizeOrigin(APP_URL) : '';
  let allowOrigin = '*';

  if (requestOrigin) {
    const norm = normalizeOrigin(requestOrigin);
    if (LOCAL_ORIGIN_RE.test(requestOrigin)) {
      allowOrigin = requestOrigin;
    } else if (app && norm === app) {
      allowOrigin = requestOrigin;
    } else if (!app) {
      allowOrigin = requestOrigin;
    } else if (app) {
      allowOrigin = APP_URL;
    }
  } else if (app) {
    allowOrigin = APP_URL;
  }

  return {
    'Access-Control-Allow-Origin': allowOrigin,
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
  };
}

export function handleOptions(req: Request): Response | null {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: getCorsHeaders(req) });
  }
  return null;
}