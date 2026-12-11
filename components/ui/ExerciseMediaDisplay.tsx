import React, { useEffect, useState } from 'react';
import { GifLoader } from './GifLoader';
import {
  isOpenGymMediaEnabled,
  openGymClipUrl,
  openGymStillUrl,
  resolveOpenGymId,
} from '../../services/openGymMediaService';

interface ExerciseMediaDisplayProps {
  exerciseName: string;
  gifPath?: string | null;
  alt: string;
  className?: string;
  preloaded?: boolean;
  onGifError?: (e: React.SyntheticEvent<HTMLImageElement, Event>) => void;
}

/**
 * Exibe mídia de exercício: clip openGym (MP4) quando houver ID mapeado;
 * senão fallback para GIF local/CDN via GifLoader.
 */
export const ExerciseMediaDisplay: React.FC<ExerciseMediaDisplayProps> = ({
  exerciseName,
  gifPath,
  alt,
  className = '',
  preloaded = false,
  onGifError,
}) => {
  const [openGymId, setOpenGymId] = useState<string | null>(null);
  const openGymOn = isOpenGymMediaEnabled();
  const [useGifFallback, setUseGifFallback] = useState(!openGymOn);
  const [resolveDone, setResolveDone] = useState(!openGymOn);
  const [videoLoading, setVideoLoading] = useState(true);

  useEffect(() => {
    if (!openGymOn) {
      setOpenGymId(null);
      setUseGifFallback(true);
      setResolveDone(true);
      return;
    }
    let cancelled = false;
    setResolveDone(false);
    setUseGifFallback(false);
    setVideoLoading(true);
    void resolveOpenGymId(exerciseName).then((id) => {
      if (cancelled) return;
      if (id) {
        setOpenGymId(id);
        setUseGifFallback(false);
      } else {
        setOpenGymId(null);
        setUseGifFallback(true);
      }
      setResolveDone(true);
    });
    return () => {
      cancelled = true;
    };
  }, [exerciseName, openGymOn]);

  if (!openGymOn || useGifFallback || !openGymId) {
    if (openGymOn && !resolveDone) {
      return (
        <div
          className={`${className} bg-slate-200 dark:bg-slate-700 animate-pulse rounded flex items-center justify-center min-h-[2rem]`}
        >
          <span className="text-[10px] text-slate-500 dark:text-slate-400">…</span>
        </div>
      );
    }
    if (!gifPath) {
      return (
        <div
          className={`${className} bg-slate-100 dark:bg-slate-800 flex items-center justify-center rounded`}
        >
          <p className="text-xs text-slate-500 dark:text-slate-400 px-2 text-center">
            Mídia não disponível
          </p>
        </div>
      );
    }
    return (
      <GifLoader
        src={gifPath}
        alt={alt}
        className={className}
        preloaded={preloaded}
        onError={onGifError}
      />
    );
  }

  const clip = openGymClipUrl(openGymId);
  const poster = openGymStillUrl(openGymId);

  return (
    <div className={`relative ${className}`}>
      {videoLoading && (
        <div className="absolute inset-0 bg-slate-200 dark:bg-slate-700 animate-pulse rounded flex items-center justify-center z-10">
          <p className="text-xs text-slate-500 dark:text-slate-400">Carregando...</p>
        </div>
      )}
      <video
        key={clip}
        src={clip}
        poster={poster}
        className={`w-full h-full object-contain ${videoLoading ? 'opacity-0' : 'opacity-100'} transition-opacity duration-300`}
        loop
        muted
        playsInline
        autoPlay
        preload={preloaded ? 'auto' : 'metadata'}
        onLoadedData={() => setVideoLoading(false)}
        onError={() => {
          setUseGifFallback(true);
          setOpenGymId(null);
        }}
      />
    </div>
  );
};