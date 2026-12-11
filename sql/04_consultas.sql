-- =============================================================================
-- 04_consultas.sql
-- 18 consultas DML para explorar, resumir y validar la base de datos.
-- Ejecutar después de 01, 02 y 03 (carga de observaciones).
-- =============================================================================

USE mercado_tasas;

-- 01. Catálogo de series
SELECT serie_id, codigo, nombre, frecuencia, unidad, ajuste_estacional
FROM series
ORDER BY codigo;

-- 02. Fuente de cada serie (JOIN)
SELECT s.codigo, s.nombre AS serie, f.nombre AS fuente, f.institucion
FROM series s
JOIN fuentes f ON f.fuente_id = s.fuente_id;

-- 03. Número de observaciones por serie (LEFT JOIN para incluir series sin datos)
SELECT s.codigo, COUNT(o.observacion_id) AS total_observaciones
FROM series s
LEFT JOIN observaciones o ON o.serie_id = s.serie_id
GROUP BY s.serie_id, s.codigo
ORDER BY s.codigo;

-- 04. Cobertura temporal y valores no nulos por serie
SELECT s.codigo,
       MIN(o.fecha)   AS primera_fecha,
       MAX(o.fecha)   AS ultima_fecha,
       COUNT(o.valor) AS valores_no_nulos
FROM series s
JOIN observaciones o ON o.serie_id = s.serie_id
GROUP BY s.serie_id, s.codigo;

-- 05. Últimas 15 observaciones de DGS10
SELECT o.fecha, o.valor
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
ORDER BY o.fecha DESC
LIMIT 15;

-- 06. Promedio anual de DGS10
SELECT YEAR(o.fecha) AS anio,
       ROUND(AVG(o.valor), 4) AS promedio
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
GROUP BY YEAR(o.fecha)
ORDER BY anio;

-- 07. Mínimo y máximo anual de DGS10
SELECT YEAR(o.fecha) AS anio,
       MIN(o.valor)  AS minimo,
       MAX(o.valor)  AS maximo
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
GROUP BY YEAR(o.fecha)
ORDER BY anio;

-- 08. Días por año con DGS10 superior a 4 %
SELECT YEAR(o.fecha) AS anio,
       COUNT(*)      AS dias_mayor_4_pct
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor > 4
GROUP BY YEAR(o.fecha)
ORDER BY anio;

-- 09. Promedio mensual de DGS10
SELECT DATE_FORMAT(o.fecha, '%Y-%m') AS mes,
       ROUND(AVG(o.valor), 5)        AS promedio
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
GROUP BY DATE_FORMAT(o.fecha, '%Y-%m')
ORDER BY mes;

-- 10. Diferencial DGS10 - DGS2 en fechas comunes (autojoin sobre observaciones)
SELECT a.fecha,
       a.valor AS dgs10,
       b.valor AS dgs2,
       ROUND(a.valor - b.valor, 5) AS diferencial
FROM observaciones a
JOIN series sa ON sa.serie_id = a.serie_id AND sa.codigo = 'DGS10'
JOIN observaciones b ON b.fecha = a.fecha
JOIN series sb ON sb.serie_id = b.serie_id AND sb.codigo = 'DGS2'
WHERE a.valor IS NOT NULL AND b.valor IS NOT NULL
ORDER BY a.fecha;

-- 11. Porcentaje de días con curva invertida (DGS10 < DGS2) por año (CTE)
WITH diferencial AS (
    SELECT a.fecha, a.valor - b.valor AS dif
    FROM observaciones a
    JOIN series sa ON sa.serie_id = a.serie_id AND sa.codigo = 'DGS10'
    JOIN observaciones b ON b.fecha = a.fecha
    JOIN series sb ON sb.serie_id = b.serie_id AND sb.codigo = 'DGS2'
    WHERE a.valor IS NOT NULL AND b.valor IS NOT NULL
)
SELECT YEAR(fecha)                           AS anio,
       COUNT(*)                              AS dias_totales,
       SUM(dif < 0)                          AS dias_invertidos,
       ROUND(100 * SUM(dif < 0) / COUNT(*), 2) AS porcentaje_invertido
FROM diferencial
GROUP BY YEAR(fecha)
ORDER BY anio;

-- 12. Métricas de evaluación por modelo
SELECT m.nombre AS modelo,
       s.codigo AS serie,
       mm.conjunto,
       mm.fecha_evaluacion,
       mm.mae,
       mm.rmse,
       mm.r2
FROM metricas_modelo mm
JOIN modelos m ON m.modelo_id = mm.modelo_id
JOIN series  s ON s.serie_id  = mm.serie_id
ORDER BY mm.fecha_evaluacion DESC;

-- 13. Predicción frente a valor real con error absoluto (primeras 15 con valor real)
SELECT p.fecha_objetivo,
       p.valor_estimado,
       p.valor_real,
       ABS(p.valor_estimado - p.valor_real) AS error_absoluto
FROM predicciones p
WHERE p.valor_real IS NOT NULL
ORDER BY p.fecha_objetivo
LIMIT 15;

-- 14. Número de predicciones por modelo (LEFT JOIN para incluir modelos sin predicciones)
SELECT m.nombre,
       COUNT(p.prediccion_id) AS total_predicciones
FROM modelos m
LEFT JOIN predicciones p ON p.modelo_id = m.modelo_id
GROUP BY m.modelo_id, m.nombre;

-- 15. Resumen general de la base (subconsultas escalares)
SELECT (SELECT COUNT(*) FROM series)         AS series,
       (SELECT COUNT(*) FROM observaciones)  AS observaciones,
       (SELECT COUNT(*) FROM modelos)        AS modelos,
       (SELECT COUNT(*) FROM predicciones)   AS predicciones,
       (SELECT COUNT(*) FROM metricas_modelo) AS evaluaciones;

-- 16. Error absoluto medio de las predicciones por mes
SELECT DATE_FORMAT(p.fecha_objetivo, '%Y-%m')          AS mes,
       COUNT(*)                                        AS n,
       ROUND(AVG(ABS(p.valor_estimado - p.valor_real)), 6) AS error_absoluto_medio
FROM predicciones p
WHERE p.valor_real IS NOT NULL
GROUP BY DATE_FORMAT(p.fecha_objetivo, '%Y-%m')
ORDER BY mes;

-- 17. Promedio móvil de 30 observaciones de DGS10 (función de ventana)
SELECT o.fecha,
       o.valor,
       ROUND(AVG(o.valor) OVER (
           ORDER BY o.fecha
           ROWS BETWEEN 29 PRECEDING AND CURRENT ROW), 4) AS promedio_movil_30
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
ORDER BY o.fecha;

-- 18. Años ordenados por volatilidad de DGS10 (desviación estándar muestral)
SELECT YEAR(o.fecha)                    AS anio,
       ROUND(STDDEV_SAMP(o.valor), 4)   AS desviacion_estandar,
       RANK() OVER (ORDER BY STDDEV_SAMP(o.valor) DESC) AS posicion
FROM observaciones o
JOIN series s ON s.serie_id = o.serie_id
WHERE s.codigo = 'DGS10' AND o.valor IS NOT NULL
GROUP BY YEAR(o.fecha)
ORDER BY posicion;
