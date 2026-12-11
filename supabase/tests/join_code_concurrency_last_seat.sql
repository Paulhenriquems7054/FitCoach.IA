-- FitCoach.IA — teste manual (staging): duas sessões na última vaga
-- NÃO EXECUTADO nesta fase (sem Postgres local). Rodar após apply 022–023b.
-- Esperado: uma redeem ok, segunda no_available_seats ou constraint.

-- Sessão A e B: autenticar dois usuários de teste e chamar em paralelo:
-- SELECT public.redeem_company_join_code('<JOIN_CODE>');