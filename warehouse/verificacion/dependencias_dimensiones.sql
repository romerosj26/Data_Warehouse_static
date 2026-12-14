\echo 'D1. colonia determina alcaldia: nombres de colonia presentes en mas de una alcaldia'
SELECT count(*) AS violaciones
FROM (SELECT colonia FROM dim_ubicacion GROUP BY colonia HAVING count(DISTINCT alcaldia) > 1) s;

\echo 'D2. mes determina bimestre: meses con mas de un bimestre'
SELECT count(*) AS violaciones
FROM (SELECT mes FROM dim_tiempo GROUP BY mes HAVING count(DISTINCT bimestre) > 1) s;

\echo 'D3. fecha determina anio, mes, dia y bimestre: fechas con mas de una combinacion'
SELECT count(*) AS violaciones
FROM (SELECT fecha FROM dim_tiempo GROUP BY fecha HAVING count(DISTINCT (anio, mes, dia, bimestre)) > 1) s;

\echo 'D4. (alcaldia, colonia) como clave candidata: pares repetidos'
SELECT count(*) - count(DISTINCT (alcaldia, colonia)) AS pares_repetidos FROM dim_ubicacion;

\echo 'D5. indice_des como clave candidata: valores repetidos y niveles'
SELECT count(*) - count(DISTINCT indice_des) AS valores_repetidos, count(*) AS niveles FROM dim_indice_des;
