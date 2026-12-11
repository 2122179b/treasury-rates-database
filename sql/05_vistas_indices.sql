-- =============================================================================
-- 05_vistas_indices.sql
-- Vistas para consultas recurrentes e índices de apoyo.
-- =============================================================================

USE mercado_tasas;

-- Resumen por serie
CREATE OR REPLACE VIEW vw_resumen_serie AS
SELECT s.serie_id,
       s.codigo,
       s.nombre,
       s.frecuencia,
       COUNT(o.observacion_id) AS registros,
       MIN(o.fecha)            AS fecha_inicial,
       MAX(o.fecha)            AS fecha_final,
       AVG(o.valor)            AS promedio,
       MIN(o.valor)            AS minimo,
       MAX(o.valor)            AS maximo
FROM series s
LEFT JOIN observaciones o ON o.serie_id = s.serie_id
GROUP BY s.serie_id, s.codigo, s.nombre, s.frecuencia;

-- Resumen por modelo (subconsultas para no duplicar filas al cruzar tablas)
CREATE OR REPLACE VIEW vw_resumen_modelo AS
SELECT m.modelo_id,
       m.nombre,
       m.tipo,
       m.estado,
       (SELECT COUNT(*) FROM predicciones p WHERE p.modelo_id = m.modelo_id) AS predicciones,
       (SELECT AVG(mm.mae)  FROM metricas_modelo mm WHERE mm.modelo_id = m.modelo_id) AS mae_promedio,
       (SELECT AVG(mm.rmse) FROM metricas_modelo mm WHERE mm.modelo_id = m.modelo_id) AS rmse_promedio
FROM modelos m;

-- Diferencial DGS10 - DGS2 listo para usar
CREATE OR REPLACE VIEW vw_diferencial_10_2 AS
SELECT a.fecha,
       a.valor - b.valor AS diferencial
FROM observaciones a
JOIN series sa ON sa.serie_id = a.serie_id AND sa.codigo = 'DGS10'
JOIN observaciones b ON b.fecha = a.fecha
JOIN series sb ON sb.serie_id = b.serie_id AND sb.codigo = 'DGS2'
WHERE a.valor IS NOT NULL AND b.valor IS NOT NULL;

-- Índices:
--   uq_serie_fecha (serie_id, fecha) ya cubre filtros por serie y rangos de fecha.
--   idx_fecha (fecha) acelera filtros y uniones solo por fecha.
--   idx_pred_fechas (fecha_origen, fecha_objetivo) acelera la evaluación de predicciones.
-- Comprobación del plan de ejecución:
EXPLAIN SELECT o.fecha, o.valor
FROM observaciones o
WHERE o.serie_id = 1 AND o.fecha BETWEEN '2024-01-01' AND '2024-12-31';
