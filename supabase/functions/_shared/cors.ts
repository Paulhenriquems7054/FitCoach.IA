const APP_URL = Deno.env.get('APP_URL') || '';

export function getCorsHeaders(): Record<string, string> {
  const origin = APP_URL || '*';
  return {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  };
}

export function handleOptions(req: Request): Response | null {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: getCorsHeaders() });
  }
  return null;
}
