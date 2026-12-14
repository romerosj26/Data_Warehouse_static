\echo 'Q1. Consumo total por alcaldia (cinco mayores)'
SELECT u.alcaldia, SUM(f.consumo_total) AS consumo_total
FROM fact_consumo_agua f
JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion
GROUP BY u.alcaldia
ORDER BY consumo_total DESC
LIMIT 5;

\echo 'Q2. Consumo total por bimestre'
SELECT t.anio, t.bimestre, SUM(f.consumo_total) AS consumo_total
FROM fact_consumo_agua f
JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
GROUP BY t.anio, t.bimestre
ORDER BY consumo_total DESC;

\echo 'Q3. Consumo promedio por nivel de indice de desarrollo'
SELECT i.indice_des, COUNT(*) AS registros,
       ROUND(AVG(f.consumo_total), 2) AS promedio_consumo_total,
       ROUND(AVG(f.consumo_prom), 2) AS promedio_consumo_prom
FROM fact_consumo_agua f
JOIN dim_indice_des i ON i.id_indice_des = f.id_indice_des
GROUP BY i.indice_des
ORDER BY promedio_consumo_total DESC;

\echo 'C1. Volumen almacenado (Tabla 2 del articulo)'
SELECT (SELECT count(*) FROM fact_consumo_agua) AS fact_consumo_agua,
       (SELECT count(*) FROM dim_ubicacion) AS dim_ubicacion,
       (SELECT count(*) FROM dim_tiempo) AS dim_tiempo,
       (SELECT count(*) FROM dim_indice_des) AS dim_indice_des;

\echo 'C2. Participacion del consumo no domestico por alcaldia (seccion 6 del articulo)'
SELECT u.alcaldia,
       ROUND(100 * SUM(ct.consumo_total) / SUM(f.consumo_total), 1) AS pct_no_domestico
FROM fact_consumo_tipo ct
JOIN dim_tipo_consumo d ON d.id_tipo_consumo = ct.id_tipo_consumo AND d.categoria = 'NO_DOMESTICO'
JOIN fact_consumo_agua f ON f.id_fact = ct.id_fact
JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion
WHERE u.alcaldia IN ('CUAUHTEMOC', 'GUSTAVO A. MADERO')
GROUP BY u.alcaldia
ORDER BY u.alcaldia;
