/**
 * Hook completo de assinatura
 * Conforme documentação de lógica de planos
 */

import { useState, useEffect, useCallback } from 'react';
import { checkSubscriptionStatus, SubscriptionStatus } from '../services/subscriptionService';
import { useUser } from '../context/UserContext';
import { isDeveloper as isPlatformDeveloperUser } from '../utils/developerUtils';
import { usePlatformAuthorization } from './usePlatformAuthorization';

export function useSubscription() {
  const { user } = useUser();
  const platformAuth = usePlatformAuthorization();
  const [status, setStatus] = useState<SubscriptionStatus | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    if (!user?.id) {
      setStatus(null);
      setLoading(false);
      return;
    }

    if (platformAuth.loading) {
      return;
    }

    if (platformAuth.platformKnown && isPlatformDeveloperUser(user)) {
      const devStatus: SubscriptionStatus = {
        isActive: true,
        planType: 'developer',
        features: {
          workoutAnalysis: true,
          customWorkouts: true,
          textChat: true,
          voiceChat: true,
          voiceMinutesDaily: Infinity,
          voiceMinutesTotal: Infinity,
          voiceUnlimitedUntil: undefined,
        },
        expiresAt: null,
        canUpgrade: false,
      };
      setStatus(devStatus);
      setLoading(false);
      setError(null);
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const subscriptionStatus = await checkSubscriptionStatus(user.id);
      setStatus(subscriptionStatus);
    } catch (err) {
      setError('Erro ao carregar assinatura');
      console.error(err);
    } finally {
      setLoading(false);
    }
  }, [user, platformAuth.loading, platformAuth.platformKnown]);

  useEffect(() => {
    refresh();
    // Atualizar a cada 5 minutos
    const interval = setInterval(refresh, 5 * 60 * 1000);
    return () => clearInterval(interval);
  }, [refresh]);

  const canAccess = useCallback((feature: string): boolean => {
    // Se status está carregando, permitir acesso (evita bloqueio durante carregamento)
    if (loading) return true;
    
    // Se não tem status, verificar se usuário está em trial de outra forma
    if (!status) {
      // Verificar trial através do user object
      if (user?.subscriptionStatus === 'trial') {
        const expiryDate = user.expiryDate || user.trialEndDate;
        if (expiryDate) {
          const today = new Date();
          today.setHours(0, 0, 0, 0);
          const expiry = new Date(expiryDate);
          expiry.setHours(0, 0, 0, 0);
          if (today <= expiry) {
            return true; // Trial ativo - permitir acesso
          }
        } else {
          return true; // Trial sem data de expiração - permitir acesso
        }
      }
      return false;
    }
    
    // Se status está ativo (inclui trial), verificar feature
    if (status.isActive) {
      return status.features[feature as keyof typeof status.features] === true;
    }
    
    // Se não está ativo, verificar se é trial expirado ou nunca teve assinatura
    return false;
  }, [status, loading, user]);

  const getRemainingMinutes = useCallback((): number => {
    if (!status || !status.isActive) return 0;
    if (status.features.voiceUnlimitedUntil) return Infinity;
    const minutes = status.features.voiceMinutesDaily;
    // Garantir que retorna um número válido
    return typeof minutes === 'number' && !isNaN(minutes) && isFinite(minutes) ? minutes : 0;
  }, [status]);

  return {
    status,
    loading,
    error,
    isPremium: status?.isActive || false,
    planType: status?.planType || null,
    canAccess,
    getRemainingMinutes,
    refresh,
  };
}
