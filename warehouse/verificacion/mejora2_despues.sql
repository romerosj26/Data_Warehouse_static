\echo '1. Dimension de tipo de consumo en la base'
SELECT to_regclass('public.dim_tipo_consumo') IS NOT NULL AS existe_dim_tipo_consumo,
       to_regclass('public.fact_consumo_tipo') IS NOT NULL AS existe_fact_consumo_tipo;
SELECT id_tipo_consumo, categoria FROM dim_tipo_consumo ORDER BY id_tipo_consumo;

\echo '2. Filas del hecho original y del hecho por tipo (tres por cada fila original)'
SELECT (SELECT count(*) FROM fact_consumo_agua) AS filas_fact_consumo_agua,
       (SELECT count(*) FROM fact_consumo_tipo) AS filas_fact_consumo_tipo;

\echo '3. Consumo por tipo de uso en Cuauhtemoc y Miguel Hidalgo'
SELECT u.alcaldia, d.categoria, SUM(ct.consumo_total) AS consumo_total,
       ROUND(100 * SUM(ct.consumo_total)
             / SUM(SUM(ct.consumo_total)) OVER (PARTITION BY u.alcaldia), 2) AS porcentaje_alcaldia
FROM fact_consumo_tipo ct
JOIN dim_tipo_consumo d ON d.id_tipo_consumo = ct.id_tipo_consumo
JOIN fact_consumo_agua f ON f.id_fact = ct.id_fact
JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion
WHERE u.alcaldia ILIKE 'cuauh%' OR u.alcaldia ILIKE 'miguel%'
GROUP BY u.alcaldia, d.categoria ORDER BY u.alcaldia, d.categoria;

\echo '4. La suma por tipo frente al consumo_total original'
SELECT (SELECT SUM(consumo_total) FROM fact_consumo_agua) AS suma_consumo_total,
       (SELECT SUM(consumo_total) FROM fact_consumo_tipo) AS suma_por_tipo;

\echo '5. Vista por alcaldia, bimestre y tipo (primeras filas)'
SELECT alcaldia, bimestre, categoria, consumo_total, porcentaje_alcaldia
FROM vista_consumo_alcaldia_tipo ORDER BY alcaldia, bimestre, categoria LIMIT 9;
