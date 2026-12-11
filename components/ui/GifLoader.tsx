import React, { useState, useEffect, useMemo } from 'react';
import { coalesceGifLocalPath } from '../../services/exerciseGifService';
import { useGifMediaFallback } from '../../hooks/useGifMediaFallback';
import { markLocalGifsAsLfsPointers } from '../../services/gifLocalMaterialization';
import { getGifCdnBaseUrl } from '../../services/gifUrlService';

interface GifLoaderProps {
  src: string;
  alt: string;
  className?: string;
  onError?: (e: React.SyntheticEvent<HTMLImageElement, Event>) => void;
  preloaded?: boolean;
}

export const GifLoader: React.FC<GifLoaderProps> = ({
  src,
  alt,
  className = '',
  onError,
  preloaded = false,
}) => {
  const [isLoading, setIsLoading] = useState(!preloaded);
  const [hasError, setHasError] = useState(false);
  const [lfsHint, setLfsHint] = useState(false);

  const localPath = useMemo(() => coalesceGifLocalPath(src), [src]);
  const { displaySrc, failed, handleImageError, gifUrls } = useGifMediaFallback(
    localPath || src,
    preloaded,
  );

  useEffect(() => {
    setHasError(false);
    setIsLoading(!preloaded);
    if (import.meta.env.DEV && src) {
      console.log('[GifLoader]', { src, localPath, displaySrc, cdn: gifUrls.cdn });
    }
  }, [src, localPath, displaySrc, preloaded, gifUrls.cdn]);

  useEffect(() => {
    if (preloaded) setIsLoading(false);
  }, [preloaded]);

  useEffect(() => {
    setHasError(failed);
    if (failed) setIsLoading(false);
  }, [failed]);

  const handleLoad = () => {
    setIsLoading(false);
    setHasError(false);
  };

  const handleError = (e: React.SyntheticEvent<HTMLImageElement, Event>) => {
    if (handleImageError()) {
      setIsLoading(true);
      setHasError(false);
      return;
    }
    setIsLoading(false);
    setHasError(true);
    if (import.meta.env.DEV && !getGifCdnBaseUrl() && localPath) {
      void fetch(localPath, { cache: 'no-store' })
        .then((r) => r.text())
        .then((text) => {
          if (text.startsWith('version https://git-lfs.github.com/spec/v1')) {
            markLocalGifsAsLfsPointers();
            setLfsHint(true);
          }
        })
        .catch(() => {});
    }
    onError?.(e);
  };

  return (
    <div className={`relative ${className}`}>
      {isLoading && !hasError && (
        <div className="absolute inset-0 bg-slate-200 dark:bg-slate-700 animate-pulse flex items-center justify-center rounded z-10">
          <span className="text-[10px] text-slate-500">Carregando…</span>
        </div>
      )}

      {!hasError && displaySrc ? (
        <img
          key={displaySrc}
          src={displaySrc}
          alt={alt}
          className={`w-full h-full object-contain ${isLoading ? 'opacity-0' : 'opacity-100'} transition-opacity duration-200`}
          loading={preloaded ? 'eager' : 'lazy'}
          decoding="async"
          onLoad={handleLoad}
          onError={handleError}
        />
      ) : null}

      {hasError && (
        <div className="absolute inset-0 bg-slate-100 dark:bg-slate-800 flex flex-col items-center justify-center rounded p-1 z-20">
          <p className="text-xs text-slate-500 text-center">GIF não disponível</p>
          {import.meta.env.DEV && lfsHint && (
            <p className="text-[9px] text-amber-600 dark:text-amber-400 text-center mt-1 px-1 leading-tight">
              Git LFS: rode <code className="font-mono">git lfs pull</code> ou configure{' '}
              <code className="font-mono">VITE_GIF_CDN_URL</code> no .env.local
            </p>
          )}
          {import.meta.env.DEV && !lfsHint && (
            <p className="text-[9px] text-slate-400 break-all text-center mt-1 leading-tight">
              {localPath}
            </p>
          )}
        </div>
      )}
    </div>
  );
};