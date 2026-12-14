\echo '1. Tablas del registro de alertas en la base'
SELECT to_regclass('public.alerta_atipica') IS NOT NULL AS existe_alerta_atipica,
       to_regclass('public.revision_alerta') IS NOT NULL AS existe_revision_alerta;

\echo '2. Tablas del esquema publico'
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;
