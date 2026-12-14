\echo '1. Tablas del registro de alertas en la base'
SELECT to_regclass('public.alerta_atipica') IS NOT NULL AS existe_alerta_atipica,
       to_regclass('public.revision_alerta') IS NOT NULL AS existe_revision_alerta;

\echo '2. Alertas generadas con la ecuacion A_g del articulo (umbral 3), por bimestre'
SELECT anio, bimestre, count(*) AS alertas, ROUND(max(puntaje_ag), 2) AS puntaje_maximo
FROM alerta_atipica GROUP BY anio, bimestre ORDER BY anio, bimestre;

\echo '3. Diez alertas con mayor puntaje'
SELECT u.alcaldia, u.colonia, a.bimestre, a.consumo_agregado, ROUND(a.puntaje_ag, 2) AS puntaje_ag
FROM alerta_atipica a JOIN dim_ubicacion u ON u.id_ubicacion = a.id_ubicacion
ORDER BY a.puntaje_ag DESC LIMIT 10;

\echo '4. Registro de revisiones de prueba sobre las tres alertas de mayor puntaje'
INSERT INTO revision_alerta (id_ubicacion, anio, bimestre, fecha_revision, resultado, observaciones)
SELECT x.id_ubicacion, x.anio, x.bimestre, clock_timestamp(), v.resultado, v.observaciones
FROM (SELECT a.*, row_number() OVER (ORDER BY a.puntaje_ag DESC) AS rn FROM alerta_atipica a) x
JOIN (VALUES
    (1, 'FUGA_CONFIRMADA', 'Registro de prueba para verificar el flujo de revision'),
    (2, 'CONSUMO_LEGITIMO', 'Registro de prueba para verificar el flujo de revision'),
    (3, 'SIN_DETERMINAR', 'Registro de prueba para verificar el flujo de revision'),
    (3, 'CONSUMO_LEGITIMO', 'Segunda revision de prueba de la misma alerta')
) AS v(rn, resultado, observaciones) ON v.rn = x.rn;

\echo '5. Alertas con su ultima revision'
SELECT alcaldia, colonia, bimestre, puntaje_ag, resultado, observaciones
FROM vista_alertas_revisadas WHERE resultado IS NOT NULL ORDER BY puntaje_ag DESC;

\echo '6. Revisiones registradas por resultado y alertas con mas de una revision'
SELECT resultado, count(*) AS revisiones FROM revision_alerta GROUP BY resultado ORDER BY resultado;
SELECT count(*) AS alertas_con_mas_de_una_revision FROM (
    SELECT 1 FROM revision_alerta GROUP BY id_ubicacion, anio, bimestre HAVING count(*) > 1
) s;

\echo '7. Un resultado fuera del catalogo es rechazado'
DO $$
BEGIN
    INSERT INTO revision_alerta (id_ubicacion, anio, bimestre, resultado)
    SELECT id_ubicacion, anio, bimestre, 'INVALIDO' FROM alerta_atipica LIMIT 1;
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Resultado INVALIDO rechazado por la restriccion CHECK';
END $$;
