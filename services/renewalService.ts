/**
 * Serviço de renovação automática de assinaturas
 * Conforme documentação de lógica de planos
 */

import { logger } from '../utils/logger';

/**
 * Verifica e renova assinaturas que precisam ser renovadas
 * Conforme documentação de lógica de planos
 */
/**
 * @deprecated Renovações devem executar apenas via Edge Function `check-subscription-renewals`.
 */
export async function checkAndRenewSubscriptions(): Promise<void> {
  logger.warn(
    'checkAndRenewSubscriptions no cliente foi desativado. Use o job check-subscription-renewals.',
    'renewalService'
  );
}

/**
 * Calcula a próxima data de cobrança baseado no tipo de plano
 * Conforme documentação de lógica de planos
 */
function calculateNextBillingDate(
  planType: string,
  currentDate: Date
): Date {
  const nextDate = new Date(currentDate);

  if (planType.includes('monthly') || planType.includes('b2b') || planType.includes('personal')) {
    nextDate.setMonth(nextDate.getMonth() + 1);
  } else if (planType === 'annual' || planType.includes('annual')) {
    nextDate.setFullYear(nextDate.getFullYear() + 1);
  } else {
    // Padrão: mensal
    nextDate.setMonth(nextDate.getMonth() + 1);
  }

  return nextDate;
}

// Função removida - agora usa checkCaktoPaymentStatus de caktoService.ts

/**
 * Envia email de confirmação de renovação
 * TODO: Implementar serviço de email (Supabase Edge Function ou Resend/SendGrid)
 */
async function sendRenewalConfirmationEmail(userId: string): Promise<void> {
  // Placeholder - implementar envio de email real
  // Exemplo usando Supabase Edge Function ou serviço de email (Resend, SendGrid, etc.)
  logger.info(`Email de confirmação de renovação enviado para usuário ${userId}`, 'renewalService');
  // TODO: Implementar chamada real ao serviço de email
}

/**
 * Envia email de notificação de falha no pagamento
 * TODO: Implementar serviço de email (Supabase Edge Function ou Resend/SendGrid)
 */
async function sendPaymentFailedEmail(userId: string): Promise<void> {
  // Placeholder - implementar envio de email real
  // Exemplo usando Supabase Edge Function ou serviço de email (Resend, SendGrid, etc.)
  logger.warn(`Email de falha no pagamento enviado para usuário ${userId}`, 'renewalService');
  // TODO: Implementar chamada real ao serviço de email
}

