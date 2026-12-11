import { useEffect, useRef } from 'react';
import { useUser } from '../context/UserContext';
import { clearLoginSession } from '../services/databaseService';
import { clearActiveCompanySession } from '../services/consumptionCompanyContext';
import { clearClientAuthorizationCaches } from '../auth/authorizationClientCaches';
import { clearStudentAiLocalUiState } from '../services/studentAiLocalUi';
import { useToast } from '../components/ui/Toast';
import { Goal } from '../types';

/**
 * Hook para logout automático após período de inatividade
 */
export const useAutoLogout = (timeoutMinutes: number = 30) => {
  const { user, setUser } = useUser();
  const { showWarning, showInfo } = useToast();
  const timeoutRef = useRef<NodeJS.Timeout | null>(null);
  const warningTimeoutRef = useRef<NodeJS.Timeout | null>(null);
  const lastActivityRef = useRef<number>(Date.now());

  const resetTimer = () => {
    lastActivityRef.current = Date.now();
    
    // Limpar timers existentes
    if (timeoutRef.current) {
      clearTimeout(timeoutRef.current);
    }
    if (warningTimeoutRef.current) {
      clearTimeout(warningTimeoutRef.current);
    }

    const timeoutMs = timeoutMinutes * 60 * 1000;
    const warningMs = timeoutMs - 60000; // Avisar 1 minuto antes

    // Timer de aviso
    warningTimeoutRef.current = setTimeout(() => {
      showWarning('Você será desconectado em 1 minuto por inatividade.');
    }, warningMs);

    // Timer de logout
    timeoutRef.current = setTimeout(() => {
      handleLogout();
    }, timeoutMs);
  };

  const handleLogout = async () => {
    showInfo('Sessão expirada por inatividade. Faça login novamente.');
    
    await clearLoginSession();
    clearActiveCompanySession();
    clearClientAuthorizationCaches();
    clearStudentAiLocalUiState(user?.id);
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
    
    // NÃO limpar flag de apresentação - usuário já viu, não precisa ver novamente
    // Redirecionar para a página de login (não mostrar apresentação novamente)
    window.location.hash = '#/login';
  };

  useEffect(() => {
    // Eventos que indicam atividade do usuário
    const events = ['mousedown', 'mousemove', 'keypress', 'scroll', 'touchstart', 'click'];
    
    const handleActivity = (e: Event) => {
      // Ignorar eventos de scroll dentro do sidebar
      const target = e.target as HTMLElement;
      const sidebar = document.getElementById('sidebar-navigation');
      if (sidebar && sidebar.contains(target)) {
        // Não resetar timer para scroll dentro do sidebar
        return;
      }
      resetTimer();
    };

    // Adicionar listeners
    events.forEach(event => {
      document.addEventListener(event, handleActivity, { passive: true });
    });

    // Iniciar timer
    resetTimer();

    // Cleanup
    return () => {
      events.forEach(event => {
        document.removeEventListener(event, handleActivity);
      });
      
      if (timeoutRef.current) {
        clearTimeout(timeoutRef.current);
      }
      if (warningTimeoutRef.current) {
        clearTimeout(warningTimeoutRef.current);
      }
    };
  }, [timeoutMinutes, setUser, showWarning, showInfo]);

  return { resetTimer };
};

