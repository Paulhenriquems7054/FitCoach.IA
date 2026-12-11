import React, { useState, useEffect, useRef } from 'react';
import { useGifMediaFallback } from '../../hooks/useGifMediaFallback';

interface SimpleGifDisplayProps {
  src: string;
  alt: string;
  className?: string;
}

/**
 * Exibe GIF com fallback local ↔ CDN (ver `gifUrlService`).
 */
export const SimpleGifDisplay: React.FC<SimpleGifDisplayProps> = ({ src, alt, className = '' }) => {
  const [isLoading, setIsLoading] = useState(true);
  const [hasError, setHasError] = useState(false);
  const imgRef = useRef<HTMLImageElement>(null);

  const { displaySrc, failed, handleImageError } = useGifMediaFallback(src);

  useEffect(() => {
    setHasError(false);
    setIsLoading(true);
  }, [src, displaySrc]);

  useEffect(() => {
    if (failed) {
      setIsLoading(false);
      setHasError(true);
    }
  }, [failed]);

  useEffect(() => {
    if (!displaySrc) return;
    const t = setTimeout(() => setIsLoading(false), 8000);
    if (imgRef.current?.complete && imgRef.current.naturalHeight !== 0) {
      setIsLoading(false);
      clearTimeout(t);
    }
    return () => clearTimeout(t);
  }, [displaySrc]);

  const handleLoad = () => {
    setIsLoading(false);
    setHasError(false);
  };

  const handleError = () => {
    if (handleImageError()) {
      setIsLoading(true);
      setHasError(false);
      return;
    }
    setIsLoading(false);
    setHasError(true);
  };

  if (hasError) {
    return (
      <div className={`${className} bg-slate-100 dark:bg-slate-800 flex items-center justify-center rounded`}>
        <p className="text-xs text-slate-500 dark:text-slate-400">GIF não disponível</p>
      </div>
    );
  }

  return (
    <div className="relative w-full h-full">
      {isLoading && (
        <div className="absolute inset-0 bg-slate-200 dark:bg-slate-700 animate-pulse rounded flex items-center justify-center z-10">
          <div className="text-xs text-slate-500 dark:text-slate-400">Carregando...</div>
        </div>
      )}
      {displaySrc && (
        <img
          ref={imgRef}
          src={displaySrc}
          alt={alt}
          className={`w-full h-full object-cover ${className} ${isLoading ? 'opacity-0 invisible' : 'opacity-100 visible'} transition-opacity duration-300`}
          onLoad={handleLoad}
          onError={handleError}
          loading="lazy"
          decoding="async"
        />
      )}
    </div>
  );
};