/**
 * Edge Function send-email
 * Fase 018: autenticação interna obrigatória; sem uso legítimo no app TS em produção.
 * Depende do painel: verify_jwt não substitui autorização abaixo.
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { getBearerToken } from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';
import { timingSafeEqualString } from '../_shared/secret_compare.ts';

const SERVICE_ROLE = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const INTERNAL_SECRET = Deno.env.get('SEND_EMAIL_INTERNAL_SECRET') ?? '';
const MAX_SUBJECT_LEN = 200;
const MAX_HTML_LEN = 50_000;

interface EmailPayload {
  to: string;
  subject: string;
  html: string;
  text?: string;
}

function requireInternalCaller(req: Request): boolean {
  const bearer = getBearerToken(req);
  if (bearer && SERVICE_ROLE.length > 0 && timingSafeEqualString(bearer, SERVICE_ROLE)) {
    return true;
  }
  const internal = req.headers.get('x-internal-email-secret') ?? '';
  if (INTERNAL_SECRET.length > 0 && timingSafeEqualString(internal, INTERNAL_SECRET)) {
    return true;
  }
  return false;
}

function isAllowedRecipient(to: string): boolean {
  if (!to || to.length > 320) return false;
  const basicEmail = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(to);
  return basicEmail;
}

serve(async (req) => {
  const opt = handleOptions(req);
  if (opt) return opt;

  const cors = getCorsHeaders();

  if (!requireInternalCaller(req)) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  try {
    const { to, subject, html, text }: EmailPayload = await req.json();

    if (!to || !subject || !html) {
      return new Response(
        JSON.stringify({ error: 'Missing required fields' }),
        { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    if (!isAllowedRecipient(to) || subject.length > MAX_SUBJECT_LEN || html.length > MAX_HTML_LEN) {
      return new Response(JSON.stringify({ error: 'Invalid payload' }), {
        status: 400,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const RESEND_API_KEY = Deno.env.get('RESEND_API_KEY');

    if (RESEND_API_KEY) {
      const resendResponse = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${RESEND_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: Deno.env.get('EMAIL_FROM') || 'FitCoach.IA <noreply@fitcoach.ia>',
          to: [to],
          subject,
          html,
          text: text || html.replace(/<[^>]*>/g, ''),
        }),
      });

      if (!resendResponse.ok) {
        console.error('Resend API error', { status: resendResponse.status });
        return new Response(JSON.stringify({ error: 'Email delivery failed' }), {
          status: 502,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }

      const result = await resendResponse.json();
      return new Response(
        JSON.stringify({ success: true, messageId: result.id }),
        { status: 200, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const SENDGRID_API_KEY = Deno.env.get('SENDGRID_API_KEY');

    if (SENDGRID_API_KEY) {
      const sendgridResponse = await fetch('https://api.sendgrid.com/v3/mail/send', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${SENDGRID_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          personalizations: [{ to: [{ email: to }] }],
          from: { email: Deno.env.get('EMAIL_FROM') || 'noreply@fitcoach.ia' },
          subject,
          content: [
            { type: 'text/html', value: html },
            { type: 'text/plain', value: text || html.replace(/<[^>]*>/g, '') },
          ],
        }),
      });

      if (!sendgridResponse.ok) {
        console.error('SendGrid API error', { status: sendgridResponse.status });
        return new Response(JSON.stringify({ error: 'Email delivery failed' }), {
          status: 502,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }

      return new Response(JSON.stringify({ success: true }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    console.log('Email skipped (no provider configured)', { subjectLength: subject.length });
    return new Response(
      JSON.stringify({ success: true, message: 'Email provider not configured' }),
      { status: 200, headers: { ...cors, 'Content-Type': 'application/json' } }
    );
  } catch (error) {
    console.error('Email error');
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
