
import React, { useEffect, useRef, useMemo } from 'react';
import { useRouter } from '../../hooks/useRouter';
import { useI18n } from '../../context/I18nContext';
import { useAuthorization } from '../../context/AuthorizationContext';
import { deriveSidebarNav } from '../../routes/deriveSidebarNav';
import { isDemoSeedEnvironmentAllowed } from '../../utils/demoSeedGuard';
import { HomeIcon } from '../icons/HomeIcon';
import { ChartBarIcon } from '../icons/ChartBarIcon';
import { XIcon } from '../icons/XIcon';
import { TrophyIcon } from '../icons/TrophyIcon';
import { BookOpenIcon } from '../icons/BookOpenIcon';
import { UserCircleIcon } from '../icons/UserCircleIcon';
import { CogIcon } from '../icons/CogIcon';
import { HeartIcon } from '../icons/HeartIcon';
import { TrendingUpIcon } from '../icons/TrendingUpIcon';
import { ShieldCheckIcon } from '../icons/ShieldCheckIcon';
import { UsersIcon } from '../icons/UsersIcon';
import { KeyIcon } from '../icons/KeyIcon';
import { CalendarIcon } from '../icons/CalendarIcon';

interface SidebarProps {
  open: boolean;
  setOpen: (open: boolean) => void;
}

function classNames(...classes: string[]) {
  return classes.filter(Boolean).join(' ');
}

type IconComponent = React.ComponentType<{ className?: string; 'aria-hidden'?: boolean }>;

function SparklesIconFallback(props: { className?: string }) {
  return <HeartIcon {...props} />;
}

const ICON_BY_ID: Record<string, IconComponent> = {
  home: HomeIcon,
  wellness: HeartIcon,
  library: BookOpenIcon,
  challenges: TrophyIcon,
  analysis: TrendingUpIcon,
  reports: ChartBarIcon,
  calendar: CalendarIcon,
  billing: ChartBarIcon,
  professional: UserCircleIcon,
  trainer: HeartIcon,
  students: UsersIcon,
  'gym-admin': ShieldCheckIcon,
  permissions: KeyIcon,
  'admin-dashboard': ChartBarIcon,
  'platform-master': KeyIcon,
  'student-ai': SparklesIconFallback,
  perfil: UserCircleIcon,
  privacy: ShieldCheckIcon,
  settings: CogIcon,
  treinos: HeartIcon,
};

const Sidebar: React.FC<SidebarProps> = ({ open, setOpen }) => {
  const { path } = useRouter();
  const { t } = useI18n();
  const { snapshot, loading } = useAuthorization();
  const scrollContainerRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (open) {
      const body = document.body;
      const html = document.documentElement;
      const originalBodyOverflow = body.style.overflow;
      const originalHtmlOverflow = html.style.overflow;
      body.style.overflow = 'hidden';
      html.style.overflow = 'hidden';
      return () => {
        body.style.overflow = originalBodyOverflow;
        html.style.overflow = originalHtmlOverflow;
      };
    }
  }, [open]);

  const navItems = useMemo(
    () => deriveSidebarNav(snapshot, loading, isDemoSeedEnvironmentAllowed()),
    [snapshot, loading],
  );

  const mainNavigation = useMemo(
    () => navItems.filter((item) => item.group !== 'account'),
    [navItems],
  );

  const userNavigation = useMemo(
    () => navItems.filter((item) => item.group === 'account'),
    [navItems],
  );

  const isCurrent = useMemo(
    () => (href: string) => {
      const cleanHref = href.substring(2);
      const cleanPath = path.startsWith('/') ? path.substring(1) : path;
      if (cleanHref === '' && (cleanPath === '' || cleanPath === '/')) return true;
      return cleanHref !== '' && cleanPath.startsWith(cleanHref);
    },
    [path],
  );

  const hrefFor = (p: string) => (p === '/' ? '#/' : `#${p}`);

  const renderLink = (item: (typeof navItems)[number]) => {
    const Icon = ICON_BY_ID[item.id] ?? HomeIcon;
    const href = hrefFor(item.path);
    const isExternal = item.external === true;
    return (
      <a
        key={item.id}
        href={href}
        target={isExternal ? '_blank' : undefined}
        rel={isExternal ? 'noopener noreferrer' : undefined}
        onClick={(e) => {
          e.preventDefault();
          setOpen(false);
          if (isExternal) {
            window.open(href, '_blank');
          } else {
            window.location.hash = href;
          }
        }}
        onKeyDown={(e) => {
          if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            setOpen(false);
            window.location.hash = href;
          }
        }}
        className={classNames(
          isCurrent(href)
            ? 'bg-slate-100 dark:bg-slate-800 text-primary-600 dark:text-primary-400'
            : 'text-slate-600 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800/50',
          'group flex items-center px-3 py-3 text-sm font-medium rounded-md transition-colors duration-200 focus:outline-none focus:ring-2 focus:ring-primary-500 focus:ring-offset-2',
        )}
        aria-current={isCurrent(href) ? 'page' : undefined}
        role="menuitem"
        tabIndex={0}
      >
        <Icon
          className={classNames(
            isCurrent(href)
              ? 'text-primary-500 dark:text-primary-400'
              : 'text-slate-400 group-hover:text-slate-500 dark:text-slate-500 dark:group-hover:text-slate-400',
            'mr-3 flex-shrink-0 h-6 w-6 transition-colors duration-200',
          )}
          aria-hidden
        />
        <span className="flex-1 text-left leading-snug break-words min-w-0">{item.label}</span>
      </a>
    );
  };

  return (
    <>
      {open && (
        <div
          className="fixed inset-0 flex z-40"
          role="dialog"
          aria-modal="true"
          aria-label="Menu de navegação"
          id="sidebar-navigation"
        >
          <div
            className="fixed inset-0 bg-gray-600 bg-opacity-75 transition-opacity"
            aria-hidden="true"
            onClick={() => setOpen(false)}
            onKeyDown={(e) => {
              if (e.key === 'Escape') {
                setOpen(false);
              }
            }}
          />
          <div
            className="relative flex-1 flex flex-col max-w-xs sm:max-w-sm w-full bg-white dark:bg-slate-900"
            onClick={(e) => e.stopPropagation()}
            style={{
              height: '100vh',
              maxHeight: '100vh',
              touchAction: 'pan-y',
            }}
          >
            <div className="absolute top-0 right-0 -mr-12 pt-2 z-50">
              <button
                type="button"
                className="ml-1 flex items-center justify-center h-10 w-10 rounded-full focus:outline-none focus:ring-2 focus:ring-inset focus:ring-white"
                onClick={() => setOpen(false)}
                aria-label="Fechar menu de navegação"
              >
                <span className="sr-only">Fechar menu</span>
                <XIcon className="h-6 w-6 text-white" aria-hidden="true" />
              </button>
            </div>

            <div
              className="bg-white dark:bg-slate-900 border-r border-slate-200 dark:border-slate-800"
              style={{
                height: '100vh',
                display: 'flex',
                flexDirection: 'column',
                position: 'relative',
                overflow: 'hidden',
              }}
            >
              <div
                className="flex items-center px-4 py-5 border-b border-slate-200 dark:border-slate-700 flex-shrink-0"
                style={{ height: '80px', zIndex: 10 }}
              >
                <h1 className="text-2xl font-bold">
                  <span className="text-primary-600">FitCoach</span>
                  <span className="text-slate-800 dark:text-slate-200">.IA</span>
                </h1>
              </div>

              <div
                ref={scrollContainerRef}
                className="overflow-y-auto flex-1"
                style={{
                  overflowX: 'hidden',
                  WebkitOverflowScrolling: 'touch',
                  scrollbarWidth: 'thin',
                  scrollbarColor: 'rgba(148, 163, 184, 0.5) transparent',
                }}
              >
                <div style={{ padding: '1rem 0.75rem 1.5rem' }}>
                  <nav className="space-y-3 mb-4" aria-label="Navegação principal">
                    {mainNavigation.map(renderLink)}
                  </nav>
                  {userNavigation.length > 0 && (
                    <nav className="space-y-3" aria-label="Navegação do usuário">
                      {userNavigation.map(renderLink)}
                    </nav>
                  )}
                  {mainNavigation.length === 0 && !loading && (
                    <p className="text-xs text-slate-500 px-3">
                      {t('sidebar.home')}
                      {' — '}
                      Nenhum item disponível para o contexto atual.
                    </p>
                  )}
                </div>
              </div>
            </div>
          </div>
          <div className="flex-shrink-0 w-14" />
        </div>
      )}
    </>
  );
};

export default Sidebar;