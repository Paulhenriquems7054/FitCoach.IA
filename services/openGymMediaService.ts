/**
 * Mídia do catálogo openGym (clips MP4 / still WebP por ID).
 * Ative com VITE_OPENGYM_MEDIA_ENABLED=true — ver docs/MEDIA_GIFS_ESTRATEGIA.md
 */

const NAME_MAP_URL = '/data/openGymNameToId.json';

let nameToIdCache: Record<string, string> | null = null;
let nameToIdLoad: Promise<Record<string, string>> | null = null;

export function normalizeOpenGymLookupKey(name: string): string {
  return name
    .toLowerCase()
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function altLookupKey(name: string): string {
  return normalizeOpenGymLookupKey(name)
    .replace(/\s+/g, '-')
    .replace(/[()]/g, '')
    .replace(/-+/g, '-');
}

export function isOpenGymMediaEnabled(): boolean {
  const flag = import.meta.env.VITE_OPENGYM_MEDIA_ENABLED;
  return flag === 'true' || flag === '1';
}

function withTrailingSlash(base: string): string {
  return base.endsWith('/') ? base : `${base}/`;
}

export function getOpenGymClipBase(): string {
  const env = import.meta.env.VITE_OPENGYM_CLIP_BASE;
  if (env && typeof env === 'string' && env.trim()) {
    return withTrailingSlash(env.trim());
  }
  return '/exercise-media/clip/';
}

export function getOpenGymStillBase(): string {
  const env = import.meta.env.VITE_OPENGYM_STILL_BASE;
  if (env && typeof env === 'string' && env.trim()) {
    return withTrailingSlash(env.trim());
  }
  return '/exercise-media/still/';
}

export function formatOpenGymId(id: string): string {
  const digits = id.replace(/\D/g, '');
  return digits.padStart(4, '0');
}

export function openGymClipUrl(id: string): string {
  return `${getOpenGymClipBase()}${formatOpenGymId(id)}.mp4`;
}

export function openGymStillUrl(id: string): string {
  return `${getOpenGymStillBase()}${formatOpenGymId(id)}.webp`;
}

async function loadNameToIdMap(): Promise<Record<string, string>> {
  if (nameToIdCache) return nameToIdCache;
  if (!nameToIdLoad) {
    nameToIdLoad = fetch(NAME_MAP_URL)
      .then((res) => {
        if (!res.ok) throw new Error(`openGym map HTTP ${res.status}`);
        return res.json() as Promise<Record<string, string>>;
      })
      .then((data) => {
        nameToIdCache = data;
        return data;
      });
  }
  return nameToIdLoad;
}

/** Resolve ID openGym a partir do nome exibido no FitCoach (PT/EN). */
export async function resolveOpenGymId(exerciseName: string): Promise<string | null> {
  if (!exerciseName?.trim() || !isOpenGymMediaEnabled()) return null;
  const table = await loadNameToIdMap();
  const primary = normalizeOpenGymLookupKey(exerciseName);
  const alt = altLookupKey(exerciseName);
  return table[primary] ?? table[alt] ?? null;
}

/** Pré-carrega o mapa (opcional, ex. biblioteca). */
export function preloadOpenGymNameMap(): void {
  if (isOpenGymMediaEnabled()) {
    void loadNameToIdMap();
  }
}