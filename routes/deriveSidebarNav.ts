/**
 * FASE 049-E — Itens de menu derivados da matriz + snapshot (sem regras paralelas).
 */

import type { AuthorizationSnapshot } from '../auth/authorizationTypes';
import { evaluateRouteAccess } from './evaluateRouteAccess';
import { filterSidebarNavByActiveHat } from './sidebarNavByHat';

export interface SidebarNavItem {
  id: string;
  label: string;
  path: string;
  group: 'main' | 'account' | 'platform' | 'gym';
  external?: boolean;
}

const NAV_CATALOG: SidebarNavItem[] = [
  { id: 'home', label: 'Início', path: '/', group: 'main' },
  { id: 'wellness', label: 'Meu Plano de Treino', path: '/wellness', group: 'main' },
  { id: 'library', label: 'Biblioteca de Exercícios', path: '/biblioteca', group: 'main' },
  { id: 'challenges', label: 'Desafios', path: '/desafios', group: 'main' },
  { id: 'analysis', label: 'Análise de Progresso', path: '/analysis', group: 'main' },
  { id: 'reports', label: 'Relatórios IA', path: '/reports', group: 'main' },
  { id: 'calendar', label: 'Calendário', path: '/calendar', group: 'main' },
  { id: 'billing', label: 'Minha Assinatura', path: '/billing', group: 'main' },
  { id: 'professional', label: 'Área Profissional', path: '/professional', group: 'main' },
  { id: 'trainer', label: 'Planos de Treino', path: '/trainer-workout', group: 'main' },
  { id: 'students', label: 'Gerenciar Alunos', path: '/student-management', group: 'gym' },
  { id: 'gym-admin', label: 'Administração da Academia', path: '/gym-admin', group: 'gym' },
  { id: 'permissions', label: 'Permissões', path: '/permissions', group: 'gym' },
  { id: 'admin-dashboard', label: 'Dashboard Técnico', path: '/admin-dashboard', group: 'platform' },
  {
    id: 'platform-master',
    label: 'Painel Master',
    path: '/platform-provision-company',
    group: 'platform',
  },
  { id: 'student-ai', label: 'Planos IA', path: '/student-ai-plans', group: 'main' },
  { id: 'perfil', label: 'Perfil', path: '/perfil', group: 'account' },
  { id: 'privacy', label: 'Privacidade', path: '/privacy', group: 'account' },
  { id: 'settings', label: 'Configurações', path: '/configuracoes', group: 'account' },
  { id: 'treinos', label: 'Treinos pré-configurados', path: '/treinos-pre-configurados', group: 'main' },
];

export function deriveSidebarNav(
  snapshot: AuthorizationSnapshot,
  loading: boolean,
  demoSeedAllowed = false,
): SidebarNavItem[] {
  const timedOut = snapshot.platform.code === 'AUTHORIZATION_TIMEOUT';

  const visible: SidebarNavItem[] = [];

  for (const entry of NAV_CATALOG) {
    const result = evaluateRouteAccess({
      path: entry.path,
      snapshot,
      loading,
      authorizationTimedOut: timedOut,
      demoSeedAllowed,
    });
    if (result.status === 'allowed') {
      visible.push(entry);
    }
  }

  if (timedOut || loading) {
    return visible;
  }

  let filtered = filterSidebarNavByActiveHat(visible, snapshot.activeHat);

  // Aluno vinculado à academia: nunca exibir assinatura B2C nem Planos IA (mesmo se activeHat ausente).
  if (snapshot.normalized.isStudentAcademy) {
    filtered = filtered.filter((i) => i.id !== 'billing' && i.id !== 'student-ai');
  }

  return filtered;
}