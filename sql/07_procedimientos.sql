-- =============================================================================
-- 07_procedimientos.sql
-- Procedimientos almacenados reutilizables.
-- =============================================================================

USE mercado_tasas;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_estadisticas_periodo$$
-- Estadísticas descriptivas de una serie en un periodo.
CREATE PROCEDURE sp_estadisticas_periodo(
    IN p_codigo VARCHAR(20),
    IN p_inicio DATE,
    IN p_fin    DATE
)
BEGIN
    SELECT s.codigo,
           COUNT(o.valor)                AS n,
           ROUND(AVG(o.valor), 4)        AS promedio,
           ROUND(STDDEV_SAMP(o.valor), 4) AS desviacion_estandar,
           MIN(o.valor)                  AS minimo,
           MAX(o.valor)                  AS maximo
    FROM observaciones o
    JOIN series s ON s.serie_id = o.serie_id
    WHERE s.codigo = p_codigo
      AND o.fecha BETWEEN p_inicio AND p_fin
      AND o.valor IS NOT NULL
    GROUP BY s.codigo;
END$$

DROP PROCEDURE IF EXISTS sp_ultimo_valor$$
-- Última observación disponible de una serie.
CREATE PROCEDURE sp_ultimo_valor(IN p_codigo VARCHAR(20))
BEGIN
    SELECT s.codigo, o.fecha, o.valor
    FROM observaciones o
    JOIN series s ON s.serie_id = o.serie_id
    WHERE s.codigo = p_codigo AND o.valor IS NOT NULL
    ORDER BY o.fecha DESC
    LIMIT 1;
END$$

DELIMITER ;

-- Ejemplos de uso:
CALL sp_estadisticas_periodo('DGS10', '2024-01-01', '2024-12-31');
CALL sp_ultimo_valor('DGS10');
