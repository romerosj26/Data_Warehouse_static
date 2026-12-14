-- Exporta a JSON los datos que muestra el dashboard para las dos mejoras.
-- Salida dentro del contenedor: /tmp/mejoras_alertas.json y /tmp/mejoras_tipo.json
\t on
\a on
\o /tmp/mejoras_alertas.json
SELECT json_agg(x ORDER BY x.puntaje_ag DESC, x.alcaldia, x.colonia)
FROM (
    SELECT alcaldia, colonia, anio, bimestre,
           consumo_agregado, puntaje_ag,
           to_char(fecha_revision, 'YYYY-MM-DD') AS fecha_revision,
           resultado, observaciones
    FROM vista_alertas_revisadas
) x;
\o /tmp/mejoras_tipo.json
SELECT json_agg(x ORDER BY x.alcaldia, x.bimestre, x.categoria)
FROM (
    SELECT alcaldia, anio, bimestre, categoria, consumo_total, porcentaje_alcaldia
    FROM vista_consumo_alcaldia_tipo
) x;
\o
