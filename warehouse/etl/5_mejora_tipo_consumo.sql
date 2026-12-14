-- ============================================
-- Mejora 2: estratificacion del consumo por tipo de uso
-- ============================================

CREATE TABLE dim_tipo_consumo (
    id_tipo_consumo SERIAL PRIMARY KEY,
    categoria VARCHAR(20) NOT NULL UNIQUE
        CHECK (categoria IN ('DOMESTICO', 'NO_DOMESTICO', 'MIXTO'))
);

INSERT INTO dim_tipo_consumo (categoria) VALUES ('DOMESTICO'), ('NO_DOMESTICO'), ('MIXTO');

CREATE TABLE fact_consumo_tipo (
    id_fact INT NOT NULL REFERENCES fact_consumo_agua(id_fact) ON DELETE CASCADE,
    id_tipo_consumo INT NOT NULL REFERENCES dim_tipo_consumo(id_tipo_consumo),
    consumo_total NUMERIC,
    consumo_prom NUMERIC,
    PRIMARY KEY (id_fact, id_tipo_consumo)
);

INSERT INTO fact_consumo_tipo (id_fact, id_tipo_consumo, consumo_total, consumo_prom)
SELECT f.id_fact, d.id_tipo_consumo, f.consumo_total_dom, f.consumo_prom_dom
FROM fact_consumo_agua f JOIN dim_tipo_consumo d ON d.categoria = 'DOMESTICO'
UNION ALL
SELECT f.id_fact, d.id_tipo_consumo, f.consumo_total_no_dom, f.consumo_prom_no_dom
FROM fact_consumo_agua f JOIN dim_tipo_consumo d ON d.categoria = 'NO_DOMESTICO'
UNION ALL
SELECT f.id_fact, d.id_tipo_consumo, f.consumo_total_mixto, f.consumo_prom_mixto
FROM fact_consumo_agua f JOIN dim_tipo_consumo d ON d.categoria = 'MIXTO';

CREATE VIEW vista_consumo_alcaldia_tipo AS
SELECT u.alcaldia, t.anio, t.bimestre, d.categoria,
       SUM(ct.consumo_total) AS consumo_total,
       ROUND(100 * SUM(ct.consumo_total)
             / NULLIF(SUM(SUM(ct.consumo_total)) OVER (PARTITION BY u.alcaldia, t.anio, t.bimestre), 0), 2)
           AS porcentaje_alcaldia
FROM fact_consumo_tipo ct
JOIN dim_tipo_consumo d ON d.id_tipo_consumo = ct.id_tipo_consumo
JOIN fact_consumo_agua f ON f.id_fact = ct.id_fact
JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion
GROUP BY u.alcaldia, t.anio, t.bimestre, d.categoria;
