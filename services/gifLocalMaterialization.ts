import { isGitLfsPointerContent } from '../utils/gitLfsPointer';
import { getGifCdnBaseUrl } from './gifUrlService';

let cached: 'real' | 'lfs' | 'unknown' = 'unknown';

/** Detecta se /GIFS local são ponteiros LFS (dev sem git lfs pull). */
export async function probeLocalGifMaterialization(): Promise<'real' | 'lfs'> {
  if (cached !== 'unknown') return cached;
  try {
    const res = await fetch('/GIFS/Abdomen/Abdominais.gif', { cache: 'no-store' });
    const buf = new Uint8Array(await res.arrayBuffer());
    cached = isGitLfsPointerContent(buf) || buf.byteLength < 500 ? 'lfs' : 'real';
  } catch {
    cached = 'lfs';
  }
  return cached;
}

export function getGifLocalMaterializationHint(): string | null {
  if (!import.meta.env.DEV) return null;
  if (getGifCdnBaseUrl()) return null;
  if (cached === 'lfs') {
    return 'Os GIFs locais são ponteiros Git LFS. Rode git lfs pull na raiz do projeto ou defina VITE_GIF_CDN_URL no .env.local (mesma URL da Vercel).';
  }
  return null;
}

export function markLocalGifsAsLfsPointers(): void {
  cached = 'lfs';
}