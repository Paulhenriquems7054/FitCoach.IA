
import React, { useState, useEffect } from 'react';
import Dashboard from '../components/Dashboard';
import { SparklesIcon } from '../components/icons/SparklesIcon';
import { useUser } from '../context/UserContext';
import { Card } from '../components/ui/Card';
import { HeartIcon } from '../components/icons/HeartIcon';
import { BookOpenIcon } from '../components/icons/BookOpenIcon';
import { TrophyIcon } from '../components/icons/TrophyIcon';
import { getAICoachTip } from '../services/geminiService';
import { Alert } from '../components/ui/Alert';
import { Button } from '../components/ui/Button';
import { useI18n } from '../context/I18nContext';
import { getAppSetting, saveAppSetting } from '../services/databaseService';
import { getAccountType } from '../utils/accountType';
import { UsersIcon } from '../components/icons/UsersIcon';
import { ChartBarIcon } from '../components/icons/ChartBarIcon';
import { TrialCounter } from '../components/TrialCounter';
import { TrialExpiredBanner } from '../components/TrialExpiredBanner';
import { TesteSemIAExpiradoBanner } from '../components/TesteSemIAExpiradoBanner';
import { UsageIndicator } from '../hooks/useSpendingTracker';
import { redirectToSalesPage } from '../constants/salesPage';
import type { User } from '../types';

/** Dashboard do aluno (academia): sem CTAs B2C nem dica automática do coach. */
function isAcademyStudentHome(user: User): boolean {
  return getAccountType(user) === 'USER_GYM' || user.tenantRole === 'student';
}

const QuickActionCard: React.FC<{ href: string; title: string; description: string; icon: React.ElementType }> = ({ href, title, description, icon: Icon }) => (
    <a href={href} className="block group">
        <Card className="h-full">
            <div className="p-6">
                <div className="flex items-center gap-4">
                    <div className="bg-primary-100 dark:bg-primary-900/50 p-3 rounded-lg">
                         <Icon className="w-6 h-6 text-primary-600 dark:text-primary-400" />
                    </div>
                    <div>
                        <h3 className="text-lg font-semibold text-slate-900 dark:text-white group-hover:text-primary-600 dark:group-hover:text-primary-400 transition-colors">
                            {title}
                        </h3>
                         <p className="text-sm text-slate-500 dark:text-slate-400">{description}</p>
                    </div>
                </div>
            </div>
        </Card>
    </a>
);


const HomePage: React.FC = () => {
  const { user } = useUser();
  const { t } = useI18n();
  const accountType = getAccountType(user);
  const isStudentHome = isAcademyStudentHome(user);
  const [coachTip, setCoachTip] = useState<string>('');
  const [showCheckin, setShowCheckin] = useState(false);

  useEffect(() => {
    let mounted = true;
    
    // Dica do coach: B2C individual apenas (aluno de academia não exibe o card)
    if (accountType !== 'USER_PERSONAL' && !isStudentHome) {
      getAICoachTip(user)
        .then(tip => {
          if (mounted) setCoachTip(tip);
        })
        .catch(err => {
          console.warn('Erro ao carregar dica de coach:', err);
          // Não definir erro, apenas não mostrar dica
        });
    }

    // Apenas mostrar checkin para usuários B2C/GYM
    if (accountType !== 'USER_PERSONAL') {
      const checkLastCheckin = async () => {
        try {
          const lastCheckin = await getAppSetting<string>('lastWeightCheckin');
          const oneWeek = 7 * 24 * 60 * 60 * 1000;
          if (mounted && (!lastCheckin || (new Date().getTime() - new Date(lastCheckin).getTime() > oneWeek))) {
            setShowCheckin(true);
          }
        } catch (error) {
          // Fallback para localStorage
          if (typeof window !== 'undefined' && mounted) {
            const lastCheckin = localStorage.getItem('lastWeightCheckin');
            const oneWeek = 7 * 24 * 60 * 60 * 1000;
            if (!lastCheckin || (new Date().getTime() - new Date(lastCheckin).getTime() > oneWeek)) {
              setShowCheckin(true);
            }
          }
        }
      };

      checkLastCheckin();
    }
    
    return () => {
      mounted = false;
    };
  }, [user, accountType, isStudentHome]);

  const handleCheckinDismiss = async () => {
    setShowCheckin(false);
    // Snooze for a day
    const snoozeDate = new Date(new Date().getTime() + (24*60*60*1000)).toISOString();
    try {
      await saveAppSetting('lastWeightCheckin', snoozeDate);
    } catch (error) {
      // Fallback para localStorage
      if (typeof window !== 'undefined') {
        localStorage.setItem('lastWeightCheckin', snoozeDate);
      }
    }
  }
  
  // Personalizar HomePage para Personal Trainers
  if (accountType === 'USER_PERSONAL') {
    return (
      <div className="max-w-7xl mx-auto space-y-6 sm:space-y-8 px-2 sm:px-4">
        {/* Banner de Trial Expirado */}
        <TrialExpiredBanner />
        
        {/* Contador de Trial (só aparece se trial estiver ativo) */}
        <TrialCounter />
        
        <div>
          <h1 className="text-2xl sm:text-3xl font-bold text-slate-900 dark:text-white">
            Olá, {user.isAnonymized ? 'Personal Trainer' : user.nome}!
          </h1>
          <p className="mt-2 text-base sm:text-lg text-slate-600 dark:text-slate-400">
            Gerencie seus clientes e acompanhe o progresso deles
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-6">
          <QuickActionCard 
            href="#/analysis"
            title="Progresso dos Alunos"
            description="Visualize o progresso de todos os seus clientes"
            icon={ChartBarIcon}
          />
          <QuickActionCard 
            href="#/student-management"
            title="Gerenciar Alunos"
            description="Adicione, remova e gerencie seus clientes"
            icon={UsersIcon}
          />
          <QuickActionCard 
            href="#/settings"
            title="Configurações"
            description="Gerencie seu código de equipe e configurações"
            icon={SparklesIcon}
          />
        </div>

        <Card>
          <div className="p-6">
            <h3 className="font-bold text-slate-900 dark:text-white mb-4">📋 Próximos Passos</h3>
            <ul className="space-y-2 text-sm text-slate-600 dark:text-slate-400">
              <li>✅ Compartilhe seu código de equipe com seus clientes</li>
              <li>✅ Acompanhe o progresso de cada cliente em "Progresso dos Alunos"</li>
              <li>✅ Gerencie seus clientes em "Gerenciar Alunos"</li>
            </ul>
          </div>
        </Card>
      </div>
    );
  }

  // HomePage padrão para USER_B2C e USER_GYM
  return (
    <div className="max-w-7xl mx-auto space-y-6 sm:space-y-8 px-2 sm:px-4">
        <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-slate-900 dark:text-white">{t('home.greeting', { name: user.isAnonymized ? t('anonymous_user') : user.nome })}</h1>
            <p className="mt-2 text-base sm:text-lg text-slate-600 dark:text-slate-400">{t('home.welcome_back')}</p>
        </div>
        
        {/* Banner de Trial Expirado */}
        <TrialExpiredBanner />
        
        {/* Banner de Teste SEM IA Expirado */}
        <TesteSemIAExpiradoBanner />
        
        {/* Contador de Trial (só aparece se trial estiver ativo) */}
        <TrialCounter />

        {showCheckin && (
            <Alert type="info" title={t('home.checkin.title')}>
                <p className="text-sm sm:text-base">{t('home.checkin.description')}</p>
                <div className="mt-4 flex flex-col sm:flex-row gap-2 sm:gap-4">
                    <Button size="sm" onClick={() => window.location.hash = '/analysis'} className="w-full sm:w-auto">{t('home.checkin.button_log')}</Button>
                    <Button size="sm" variant="secondary" onClick={handleCheckinDismiss} className="w-full sm:w-auto">{t('home.checkin.button_later')}</Button>
                </div>
            </Alert>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 sm:gap-6">
            <div className="lg:col-span-2">
                <Dashboard summary={null} />
            </div>
            <div className="space-y-6">
                {/* Indicador de Uso do Plano */}
                <UsageIndicator />

                {accountType === 'USER_GYM' ? (
                    <Card>
                        <div className="p-6 space-y-2">
                            <h3 className="font-bold text-slate-900 dark:text-white">
                                🏋️ Sua academia
                            </h3>
                            <p className="text-sm text-slate-600 dark:text-slate-400">
                                Seu acesso e limites de IA são definidos pela academia. Em dúvida sobre plano ou
                                recargas, fale com a recepção ou administração.
                            </p>
                        </div>
                    </Card>
                ) : !isStudentHome ? (
                    <Card>
                        <div className="p-6 space-y-3">
                            <h3 className="font-bold text-slate-900 dark:text-white">
                                👋 Gostou do app?
                            </h3>
                            <p className="text-sm text-slate-600 dark:text-slate-400">
                                Se você é dono(a) de academia ou personal e quer usar o FitCoach.IA com seus alunos,
                                escolha um dos planos na nossa página oficial de vendas.
                            </p>
                            <Button
                                className="w-full sm:w-auto"
                                onClick={() => redirectToSalesPage('B2B')}
                            >
                                Quero contratar para minha academia
                            </Button>
                        </div>
                    </Card>
                ) : null}

                {!isStudentHome && (
                <Card>
                    <div className="p-6">
                        <h3 className="font-bold text-slate-900 dark:text-white flex items-center gap-2">
                            <SparklesIcon className="w-5 h-5 text-primary-500" />
                            {t('home.coach_tip.title')}
                        </h3>
                        {coachTip ? (
                             <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">{coachTip}</p>
                        ) : (
                            <div className="mt-2 h-8 bg-slate-200 dark:bg-slate-700 rounded animate-pulse w-5/6"></div>
                        )}
                    </div>
                </Card>
                )}
            </div>
        </div>

        <div>
            <h2 className="text-2xl font-bold text-slate-900 dark:text-white mb-4">💪 Acesso Rápido</h2>
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                 <QuickActionCard 
                    href="#/wellness"
                    title="Meu Plano de Treino"
                    description="Visualize e gerencie seu plano de treino semanal personalizado"
                    icon={HeartIcon}
                />
                 <QuickActionCard 
                    href="#/biblioteca"
                    title="Biblioteca de Exercícios"
                    description="Explore exercícios com GIFs animados e instruções detalhadas"
                    icon={BookOpenIcon}
                />
                 <QuickActionCard 
                    href="#/desafios"
                    title="Desafios e Conquistas"
                    description="Complete desafios e ganhe pontos para manter sua motivação"
                    icon={TrophyIcon}
                />
            </div>
        </div>
    </div>
  );
};

export default HomePage;
