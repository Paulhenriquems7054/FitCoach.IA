import { useEffect, useMemo, useState, useCallback } from 'react';
import { coalesceGifLocalPath } from '../services/exerciseGifService';
import { toRenderableGifSrc } from '../services/gifCdnPathUtils';
import { getGifUrls, type GifUrlSet } from '../services/gifUrlService';

function buildCandidates(gifUrls: GifUrlSet): string[] {
  const ordered: string[] = [];
  if (gifUrls.primary) ordered.push(gifUrls.primary);
  if (gifUrls.primary === gifUrls.local && gifUrls.cdn) ordered.push(gifUrls.cdn);
  else if (gifUrls.primary !== gifUrls.local && gifUrls.local) ordered.push(gifUrls.local);
  return [...new Set(ordered)];
}

export function useGifMediaFallback(src: string, preloaded = false) {
  const localPath = useMemo(() => coalesceGifLocalPath(src), [src]);

  const gifUrls = useMemo((): GifUrlSet => {
    if (!localPath) {
      return { local: '', cdn: null, primary: '', tryCdnFirst: false } satisfies GifUrlSet;
    }
    return getGifUrls(localPath);
  }, [localPath]);

  const candidates = useMemo(() => buildCandidates(gifUrls), [gifUrls]);

  const [candidateIndex, setCandidateIndex] = useState(0);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    setCandidateIndex(0);
    setFailed(false);
  }, [localPath, candidates.join('\0')]);

  const rawSrc = candidates[candidateIndex] ?? '';
  const displaySrc = toRenderableGifSrc(rawSrc);

  const handleImageError = useCallback((): boolean => {
    if (candidateIndex < candidates.length - 1) {
      setCandidateIndex((i) => i + 1);
      setFailed(false);
      return true;
    }
    setFailed(true);
    return false;
  }, [candidateIndex, candidates.length]);

  const isAbsoluteUrl = rawSrc.startsWith('http');

  return {
    gifUrls,
    displaySrc,
    stage: failed ? ('failed' as const) : ('primary' as const),
    failed,
    handleImageError,
    preloaded,
    isAbsoluteUrl,
  };
}