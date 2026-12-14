\echo '1. Dimension de tipo de consumo en la base'
SELECT to_regclass('public.dim_tipo_consumo') IS NOT NULL AS existe_dim_tipo_consumo,
       to_regclass('public.fact_consumo_tipo') IS NOT NULL AS existe_fact_consumo_tipo;

\echo '2. Consumo por alcaldia sin desglose por tipo de uso'
SELECT u.alcaldia, SUM(f.consumo_total) AS consumo_total
FROM fact_consumo_agua f JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion
GROUP BY u.alcaldia ORDER BY consumo_total DESC LIMIT 5;
