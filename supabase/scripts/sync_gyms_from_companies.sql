-- Sincroniza public.gyms a partir de public.companies (B2B Painel Master).
-- Útil quando o dashboard do desenvolvedor conta 0 academias mas companies tem linhas.
-- Execute no SQL Editor (requer tabela gyms).

INSERT INTO public.gyms (id, name, email, is_active)
SELECT c.id::text, c.name, c.email, (c.status = 'active')
FROM public.companies c
WHERE NOT EXISTS (
  SELECT 1 FROM public.gyms g WHERE g.id = c.id::text
)
ON CONFLICT (id) DO UPDATE
SET
  name = EXCLUDED.name,
  email = EXCLUDED.email,
  is_active = EXCLUDED.is_active;

SELECT c.id, c.name, g.id AS gym_id
FROM public.companies c
LEFT JOIN public.gyms g ON g.id = c.id::text
ORDER BY c.created_at DESC;