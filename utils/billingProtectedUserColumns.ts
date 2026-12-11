/**
 * Colunas de users protegidas pelo trigger protect_users_billing_columns (migration 012).
 * Manter alinhado com supabase/migrations/012_audit_remediation.sql
 */
export const BILLING_PROTECTED_USER_COLUMNS = [
  'subscription_status',
  'plan_type',
  'expiry_date',
  'gym_id',
  'gym_role',
  'tenant_role',
  'academy_id',
  'is_gym_managed',
  'ai_subscription_status',
  'ai_plan_type',
  'ai_trial_start_at',
  'ai_trial_end_at',
  'subscription_active',
  'trial_active',
  'trial_expires_at',
  'role',
  'voice_daily_limit_seconds',
  'voice_used_today_seconds',
  'voice_balance_upsell',
  'boost_minutes_balance',
  'boost_expires_at',
  'saldo_voz_extra',
  'text_msg_count_today',
  'last_usage_date',
  'last_msg_date',
] as const;
