import React from 'react';
import { MenuIcon } from './icons/MenuIcon';
import { MoonIcon } from './icons/MoonIcon';
import { SunIcon } from './icons/SunIcon';
import { LogoutIcon } from './icons/LogoutIcon';
import { useTheme } from '../context/ThemeContext';
import { useUser } from '../context/UserContext';
import { Goal } from '../types';
import { clearLoginSession } from '../services/databaseService';
import { clearActiveCompanySession } from '../services/consumptionCompanyContext';
import { clearClientAuthorizationCaches } from '../auth/authorizationClientCaches';
import { clearStudentAiLocalUiState } from '../services/studentAiLocalUi';
import { HatContextSwitcher } from './auth/HatContextSwitcher';
import { isHatContextSwitcherEnabled } from '../auth/hatSwitcherConfig';
import { Avatar } from './ui/Avatar';
import { ActiveCompanySelector } from './ActiveCompanySelector';

interface HeaderProps {
  onMenuToggle: () => void;
  sidebarOpen?: boolean;
}

const Header: React.FC<HeaderProps> = ({ onMenuToggle, sidebarOpen = false }) => {
  const { theme, themeSetting, setThemeSetting } = useTheme();
  const { user, setUser } = useUser();

  const handleToggleTheme = () => {
    setThemeSetting(theme === 'dark' ? 'light' : 'dark');
  };

  const handleLogout = async () => {
    if (window.confirm('Tem certeza que deseja sair do sistema? Todos os dados locais serão mantidos.')) {
      // Limpar sessão de login
      await clearLoginSession();
      clearActiveCompanySession();
      clearClientAuthorizationCaches();
      clearStudentAiLocalUiState(user?.id);
      
      // Limpar dados do usuário (resetar para usuário padrão)
      setUser({
        nome: '',
        idade: 0,
        genero: 'Masculino',
        peso: 0,
        altura: 0,
        objetivo: Goal.PERDER_PESO,
        points: 0,
        disciplineScore: 0,
        completedChallengeIds: [],
        isAnonymized: false,
        weightHistory: [],
        role: 'user',
        subscription: 'free',
      });
      
      // Redirecionar para a página de login (não mostrar apresentação novamente)
      window.location.hash = '#/login';
    }
  };

  const getThemeIcon = () => {
    return theme === 'dark' ? (
      <MoonIcon className="w-4 h-4 sm:w-5 sm:h-5" />
    ) : (
      <SunIcon className="w-4 h-4 sm:w-5 sm:h-5" />
    );
  };

  const getThemeLabel = () => {
    return theme === 'dark' ? 'Escuro' : 'Claro';
  };

  return (
    <header className="bg-white/70 dark:bg-slate-900/80 backdrop-blur-lg sticky top-0 z-30 border-b border-slate-200 dark:border-slate-800">
      <div className="container mx-auto px-3 sm:px-4 md:px-6 lg:px-8">
        <div className="flex items-center justify-center h-14 sm:h-16 relative">
          {/* Menu button - left side */}
          <button
            onClick={onMenuToggle}
            className="absolute left-0 p-2 rounded-md text-slate-500 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors focus:outline-none focus:ring-2 focus:ring-primary-500 focus:ring-offset-2"
            aria-label={sidebarOpen ? "Fechar menu de navegação" : "Abrir menu de navegação"}
            aria-expanded={sidebarOpen}
            aria-controls="sidebar-navigation"
            type="button"
          >
            <MenuIcon className="w-5 h-5 sm:w-6 sm:h-6" aria-hidden="true" />
          </button>
          
          {/* Centered title */}
          <div className="flex-shrink-0">
            <a 
              href="#/" 
              className="flex items-center gap-2 focus:outline-none focus:ring-2 focus:ring-primary-500 focus:ring-offset-2 rounded"
              aria-label="Ir para página inicial"
            >
              <h1 className="text-xl sm:text-2xl md:text-3xl font-extrabold tracking-tight">
                <span className="text-primary-600 drop-shadow-lg">FitCoach</span>
                <span className="text-slate-800 dark:text-slate-200 drop-shadow-lg">.IA</span>
              </h1>
            </a>
          </div>

          {/* Right side buttons */}
          <div className="absolute right-0 flex items-center gap-1 sm:gap-2">
            {isHatContextSwitcherEnabled() ? <HatContextSwitcher /> : null}
            <ActiveCompanySelector />
            {/* User Avatar - Link to profile */}
            {user.nome && (
              <a
                href="#/profile"
                className="p-1 rounded-full hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors focus:outline-none focus:ring-2 focus:ring-primary-500 focus:ring-offset-2"
                aria-label="Ir para meu perfil"
                title={`Perfil de ${user.nome}`}
              >
                <Avatar photoUrl={user.photoUrl} name={user.nome} size="sm" />
              </a>
            )}

            {/* Theme toggle button */}
            <button
              onClick={handleToggleTheme}
              className="p-1.5 sm:p-2 rounded-md text-slate-500 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors relative group focus:outline-none focus:ring-2 focus:ring-primary-500 focus:ring-offset-2"
              aria-label={`Alternar tema. Tema atual: ${getThemeLabel()}`}
              title={`Tema: ${getThemeLabel()}`}
              type="button"
              aria-pressed={false}
            >
              {getThemeIcon()}
              <span className="hidden sm:block absolute bottom-full right-0 mb-2 px-2 py-1 text-xs text-white bg-slate-900 dark:bg-slate-700 rounded opacity-0 group-hover:opacity-100 transition-opacity whitespace-nowrap pointer-events-none">
                {getThemeLabel()}
              </span>
            </button>

            {/* Logout button */}
            <button
              onClick={handleLogout}
              className="p-1.5 sm:p-2 rounded-md text-slate-500 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 hover:text-red-600 dark:hover:text-red-400 transition-colors relative group focus:outline-none focus:ring-2 focus:ring-red-500 focus:ring-offset-2"
              aria-label="Sair do sistema"
              title="Sair do sistema"
              type="button"
            >
              <LogoutIcon className="w-4 h-4 sm:w-5 sm:h-5" aria-hidden="true" />
              <span className="hidden sm:block absolute bottom-full right-0 mb-2 px-2 py-1 text-xs text-white bg-slate-900 dark:bg-slate-700 rounded opacity-0 group-hover:opacity-100 transition-opacity whitespace-nowrap pointer-events-none">
                Sair
              </span>
            </button>
          </div>
        </div>
      </div>
    </header>
  );
};

export default Header;