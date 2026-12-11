-- Onde users.academy_id aponta? (diagnóstico FK)
SELECT
  con.conname AS constraint_name,
  att2.attname AS users_column,
  cl.relname AS foreign_table,
  ns.nspname AS foreign_schema,
  att.attname AS foreign_column,
  pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
JOIN pg_class cl ON cl.oid = con.confrelid
JOIN pg_namespace ns ON ns.oid = cl.relnamespace
JOIN pg_attribute att ON att.attrelid = con.confrelid AND att.attnum = ANY (con.confkey)
JOIN pg_attribute att2 ON att2.attrelid = con.conrelid AND att2.attnum = ANY (con.conkey)
WHERE nsp.nspname = 'public'
  AND rel.relname = 'users'
  AND con.contype = 'f'
  AND att2.attname = 'academy_id';

SELECT column_name, udt_name
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'users' AND column_name IN ('academy_id', 'gym_id');

SELECT id, name FROM public.gyms WHERE id IN (
  SELECT id::text FROM public.companies WHERE lower(email) LIKE '%paulhenrique%'
);