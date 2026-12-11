import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2';

export type AiProxyRateConsumeResult = {
  allowed: boolean;
  code?: string;
  retry_after_seconds?: number;
  operation?: string;
};

export async function consumeAiProxyRateLimit(
  supabase: SupabaseClient,
  userId: string,
  operation: string,
): Promise<AiProxyRateConsumeResult> {
  const { data, error } = await supabase.rpc('ai_proxy_rate_limit_consume', {
    p_user_id: userId,
    p_operation: operation,
  });

  if (error) {
    throw new Error('rate_limit_rpc_failed');
  }

  const payload = data as AiProxyRateConsumeResult | null;
  if (!payload || typeof payload.allowed !== 'boolean') {
    throw new Error('rate_limit_rpc_invalid');
  }
  return payload;
}

export async function releaseAiProxyRateLimit(
  supabase: SupabaseClient,
  userId: string,
): Promise<void> {
  const { error } = await supabase.rpc('ai_proxy_rate_limit_release', {
    p_user_id: userId,
  });
  if (error) {
    console.warn(
      JSON.stringify({ event: 'ai_proxy_release_failed', user_id: userId, err: error.message }),
    );
  }
}