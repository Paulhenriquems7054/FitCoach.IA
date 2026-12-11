/**
 * Landing Page - Tela Inicial do App
 *
 * Slider para ir ao login; sem fluxos promocionais de cupom (FASE 042).
 */

import React, { useState, useRef, useEffect } from 'react';
import { Logo } from '../components/Logo';
import { MoonIcon } from '../components/icons/MoonIcon';
import { SunIcon } from '../components/icons/SunIcon';
import { useTheme } from '../context/ThemeContext';

interface LandingPageProps {
  onGetStarted: () => void;
  onAnalyze?: () => void;
  onDevSkip?: () => void;
}

const LandingPage: React.FC<LandingPageProps> = () => {
  const { theme, setThemeSetting } = useTheme();
  const [sliderPosition, setSliderPosition] = useState(0);
  const [isDragging, setIsDragging] = useState(false);
  const [textOpacity, setTextOpacity] = useState(1);

  const sliderRef = useRef<HTMLDivElement>(null);
  const sliderBarRef = useRef<HTMLDivElement>(null);
  const startXRef = useRef(0);
  const maxSliderWidthRef = useRef(0);

  useEffect(() => {
    if (sliderBarRef.current) {
      maxSliderWidthRef.current = sliderBarRef.current.offsetWidth - 56;
    }
  }, []);

  const handleToggleTheme = () => {
    setThemeSetting(theme === 'dark' ? 'light' : 'dark');
  };

  const getThemeIcon = () =>
    theme === 'dark' ? <MoonIcon className="w-5 h-5" /> : <SunIcon className="w-5 h-5" />;

  const getThemeLabel = () => (theme === 'dark' ? 'Escuro' : 'Claro');

  const handlePointerDown = (e: React.PointerEvent) => {
    setIsDragging(true);
    startXRef.current = e.clientX - sliderPosition;
    (e.target as HTMLElement).setPointerCapture(e.pointerId);
  };

  const handlePointerMove = (e: React.PointerEvent) => {
    if (!isDragging) return;

    const maxWidth = maxSliderWidthRef.current;
    const newPosition = Math.max(0, Math.min(maxWidth, e.clientX - startXRef.current));
    setSliderPosition(newPosition);

    const progress = maxWidth > 0 ? newPosition / maxWidth : 0;
    setTextOpacity(Math.max(0, 1 - progress * 1.5));

    if (progress >= 0.85) {
      handleSliderComplete();
    }
  };

  const handlePointerUp = () => {
    if (!isDragging) return;
    setIsDragging(false);

    const maxWidth = maxSliderWidthRef.current;
    const progress = maxWidth > 0 ? sliderPosition / maxWidth : 0;
    if (progress >= 0.85) {
      handleSliderComplete();
    } else {
      setSliderPosition(0);
      setTextOpacity(1);
    }
  };

  const handlePointerLeave = () => {
    if (isDragging) {
      handlePointerUp();
    }
  };

  const handleSliderComplete = () => {
    if ('vibrate' in navigator) {
      navigator.vibrate(50);
    }

    const LANDING_SEEN_KEY = 'fitcoach.landing.seen';
    try {
      localStorage.setItem(LANDING_SEEN_KEY, 'true');
      window.dispatchEvent(new Event('landing-seen'));
    } catch (error) {
      console.warn('Não foi possível salvar flag de landing vista', error);
    }

    setTimeout(() => {
      window.location.hash = '#/login';
      setSliderPosition(0);
      setTextOpacity(1);
    }, 200);
  };

  const TopographicLines = () => (
    <svg
      className="absolute inset-0 w-full h-full opacity-20"
      viewBox="0 0 1200 800"
      preserveAspectRatio="none"
      style={{
        animation: 'breathe 4s ease-in-out infinite',
      }}
    >
      <defs>
        <style>{`
          @keyframes breathe {
            0%, 100% { opacity: 0.2; transform: scale(1); }
            50% { opacity: 0.3; transform: scale(1.02); }
          }
        `}</style>
      </defs>
      <path
        d="M0,400 Q300,200 600,400 T1200,400"
        stroke="#1A4D2E"
        strokeWidth="2"
        fill="none"
        opacity="0.4"
      />
      <path
        d="M0,500 Q250,300 500,500 T1200,500"
        stroke="#1A4D2E"
        strokeWidth="2"
        fill="none"
        opacity="0.3"
      />
      <path
        d="M0,300 Q350,150 700,300 T1200,300"
        stroke="#1A4D2E"
        strokeWidth="2"
        fill="none"
        opacity="0.35"
      />
      <path
        d="M0,600 Q400,400 800,600 T1200,600"
        stroke="#1A4D2E"
        strokeWidth="2"
        fill="none"
        opacity="0.25"
      />
    </svg>
  );

  return (
    <div className="min-h-screen w-full relative overflow-hidden auth-shell">
      <TopographicLines />

      <header className="fixed top-0 left-0 right-0 z-50 flex items-center justify-between px-4 sm:px-6 py-3 bg-[var(--surface)]/90 backdrop-blur-md border-b border-[var(--border)]">
        <Logo size="md" />
        <button
          type="button"
          onClick={handleToggleTheme}
          className="p-2 rounded-lg text-[var(--muted-foreground)] hover:text-[var(--foreground)] hover:bg-[var(--muted)] transition-colors"
          aria-label={`Alternar tema (${getThemeLabel()})`}
        >
          {getThemeIcon()}
        </button>
      </header>

      <main className="min-h-[100dvh] flex flex-col items-center justify-center px-4 sm:px-6 pt-20 pb-10">
        <div className="w-full max-w-4xl space-y-10 animate-fade-in">
          <div className="text-center space-y-6">
            <div className="auth-panel relative p-6 sm:p-10 text-center max-w-3xl mx-auto">
              <p className="text-xs font-semibold uppercase tracking-widest text-primary-600 dark:text-primary-400 mb-3">
                FitCoach.IA
              </p>
              <h1 className="text-3xl sm:text-4xl md:text-5xl font-serif font-bold text-[#1A4D2E] dark:text-emerald-300 mb-4 leading-tight">
                Treino inteligente, feito para você
              </h1>
              <p className="text-base sm:text-lg text-slate-700 dark:text-slate-300 max-w-xl mx-auto leading-relaxed">
                Converse com seu coach de IA, acompanhe planos e evolua com desafios personalizados.
              </p>
            </div>

            <div className="w-full max-w-md mx-auto px-2">
              <div
                ref={sliderBarRef}
                className="relative w-full h-14 sm:h-16 bg-primary-700 dark:bg-primary-600 rounded-full shadow-md overflow-hidden"
                style={{
                  position: 'relative',
                }}
              >
                <div
                  className="absolute inset-0 bg-gradient-to-r from-transparent via-white/15 to-transparent motion-reduce:hidden"
                  style={{
                    animation: 'shimmer 3s infinite',
                  }}
                />
                <style>{`
                  @keyframes shimmer {
                    0% { transform: translateX(-100%); }
                    100% { transform: translateX(100%); }
                  }
                `}</style>

                <div
                  className="absolute inset-0 flex items-center justify-center pointer-events-none z-10"
                  style={{ opacity: textOpacity }}
                >
                  <span className="text-white/95 font-semibold text-sm sm:text-base tracking-wide">
                    Deslize para entrar
                  </span>
                </div>

                <div
                  ref={sliderRef}
                  className="absolute top-1.5 left-1.5 w-11 h-11 sm:w-12 sm:h-12 bg-white dark:bg-slate-100 rounded-full shadow-md cursor-grab active:cursor-grabbing flex items-center justify-center z-20 transition-transform overflow-hidden touch-manipulation"
                  style={{
                    transform: `translateX(${sliderPosition}px)`,
                    touchAction: 'none',
                  }}
                  onPointerDown={handlePointerDown}
                  onPointerMove={handlePointerMove}
                  onPointerUp={handlePointerUp}
                  onPointerLeave={handlePointerLeave}
                >
                  <svg
                    className="w-6 h-6 text-primary-700"
                    fill="none"
                    viewBox="0 0 24 24"
                    strokeWidth={2.5}
                    stroke="currentColor"
                  >
                    <path
                      strokeLinecap="round"
                      strokeLinejoin="round"
                      d="M13.5 4.5L21 12m0 0l-7.5 7.5M21 12H3"
                    />
                  </svg>
                </div>
              </div>
            </div>
          </div>
        </div>
      </main>
    </div>
  );
};

export default LandingPage;