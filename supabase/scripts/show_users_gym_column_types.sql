-- Tipos de colunas de vínculo com academia (diagnóstico schema legado)
SELECT column_name, udt_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN ('gym_id', 'academy_id', 'academias_id', 'gym_role', 'tenant_role')
ORDER BY column_name;