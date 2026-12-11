-- =============================================================================
-- 06_transacciones.sql
-- Demuestra control transaccional: COMMIT (confirmar) y ROLLBACK (revertir).
-- Las transacciones garantizan que un conjunto de cambios sea atómico.
-- =============================================================================

USE mercado_tasas;

-- Caso 1: COMMIT
-- Registra una evaluación de validación con métricas aún no calculadas (NULL).
-- Ejecutar una sola vez por día: la restricción uq_metrica impide duplicados.
START TRANSACTION;
INSERT INTO metricas_modelo (modelo_id, serie_id, fecha_evaluacion, conjunto)
SELECT m.modelo_id, s.serie_id, CURRENT_DATE(), 'VALIDACION'
FROM modelos m
CROSS JOIN series s
WHERE m.nombre = 'Regresión lineal con rezagos'
  AND s.codigo = 'DGS10';
COMMIT;

-- Caso 2: ROLLBACK
-- Inserta un registro de prueba, lo verifica y lo revierte.
START TRANSACTION;
INSERT INTO metricas_modelo (modelo_id, serie_id, fecha_evaluacion, conjunto)
SELECT m.modelo_id, s.serie_id, '2000-01-01', 'PRUEBA_TEMPORAL'
FROM modelos m
CROSS JOIN series s
WHERE m.nombre = 'Regresión lineal con rezagos'
  AND s.codigo = 'DGS10';

SELECT COUNT(*) AS antes_de_revertir
FROM metricas_modelo
WHERE conjunto = 'PRUEBA_TEMPORAL';   -- esperado: 1

ROLLBACK;

SELECT COUNT(*) AS despues_de_revertir
FROM metricas_modelo
WHERE conjunto = 'PRUEBA_TEMPORAL';   -- esperado: 0

-- Caso 3: integridad referencial
-- Una observación con serie_id inexistente es rechazada por la clave foránea:
-- INSERT INTO observaciones (serie_id, fecha, valor) VALUES (999, '2026-01-01', 4.5);
-- ERROR 1452: Cannot add or update a child row: a foreign key constraint fails
