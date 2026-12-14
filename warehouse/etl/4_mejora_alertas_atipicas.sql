-- ============================================
-- Mejora 1: registro y revision de zonas atipicas
-- ============================================

CREATE TABLE alerta_atipica (
    id_ubicacion INT NOT NULL REFERENCES dim_ubicacion(id_ubicacion),
    anio INT NOT NULL,
    bimestre INT NOT NULL,
    consumo_agregado NUMERIC NOT NULL,
    puntaje_ag NUMERIC NOT NULL,
    PRIMARY KEY (id_ubicacion, anio, bimestre)
);

CREATE TABLE revision_alerta (
    id_ubicacion INT NOT NULL,
    anio INT NOT NULL,
    bimestre INT NOT NULL,
    fecha_revision TIMESTAMP NOT NULL DEFAULT now(),
    resultado VARCHAR(20) NOT NULL
        CHECK (resultado IN ('FUGA_CONFIRMADA', 'CONSUMO_LEGITIMO', 'SIN_DETERMINAR')),
    observaciones TEXT,
    PRIMARY KEY (id_ubicacion, anio, bimestre, fecha_revision),
    FOREIGN KEY (id_ubicacion, anio, bimestre)
        REFERENCES alerta_atipica (id_ubicacion, anio, bimestre) ON DELETE CASCADE
);

CREATE FUNCTION generar_alertas_atipicas(p_umbral NUMERIC DEFAULT 3)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    n INT;
BEGIN
    WITH agregado AS (
        SELECT f.id_ubicacion, t.anio, t.bimestre,
               SUM(COALESCE(f.consumo_total, 0)) AS consumo_agregado
        FROM fact_consumo_agua f
        JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
        GROUP BY f.id_ubicacion, t.anio, t.bimestre
    ),
    puntuado AS (
        SELECT a.id_ubicacion, a.anio, a.bimestre, a.consumo_agregado,
               ABS(a.consumo_agregado - AVG(a.consumo_agregado) OVER w)
                 / (COALESCE(STDDEV_POP(a.consumo_agregado) OVER w, 0) + 1e-9) AS puntaje_ag
        FROM agregado a
        JOIN dim_ubicacion u ON u.id_ubicacion = a.id_ubicacion
        WINDOW w AS (PARTITION BY u.alcaldia, a.anio, a.bimestre)
    )
    INSERT INTO alerta_atipica (id_ubicacion, anio, bimestre, consumo_agregado, puntaje_ag)
    SELECT id_ubicacion, anio, bimestre, consumo_agregado, puntaje_ag
    FROM puntuado
    WHERE puntaje_ag >= p_umbral
    ON CONFLICT (id_ubicacion, anio, bimestre)
    DO UPDATE SET consumo_agregado = EXCLUDED.consumo_agregado,
                  puntaje_ag = EXCLUDED.puntaje_ag;
    GET DIAGNOSTICS n = ROW_COUNT;
    RETURN n;
END;
$$;

CREATE VIEW vista_alertas_revisadas AS
SELECT u.alcaldia, u.colonia, a.anio, a.bimestre,
       a.consumo_agregado, ROUND(a.puntaje_ag, 2) AS puntaje_ag,
       r.fecha_revision, r.resultado, r.observaciones
FROM alerta_atipica a
JOIN dim_ubicacion u ON u.id_ubicacion = a.id_ubicacion
LEFT JOIN LATERAL (
    SELECT rv.fecha_revision, rv.resultado, rv.observaciones
    FROM revision_alerta rv
    WHERE rv.id_ubicacion = a.id_ubicacion AND rv.anio = a.anio AND rv.bimestre = a.bimestre
    ORDER BY rv.fecha_revision DESC
    LIMIT 1
) r ON TRUE;

SELECT generar_alertas_atipicas(3);
