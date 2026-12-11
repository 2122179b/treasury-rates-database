-- =============================================================================
-- 01_esquema.sql
-- Crea la base de datos mercado_tasas y todas sus tablas.
-- Requisito: MySQL 8.0.16 o superior (las restricciones CHECK se aplican).
-- Ejecutar en una instalación limpia:  mysql -u root -p < sql/01_esquema.sql
-- =============================================================================

DROP DATABASE IF EXISTS mercado_tasas;
CREATE DATABASE mercado_tasas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE mercado_tasas;

-- Procedencia de los datos: plataforma, institución, URL y fecha de consulta
CREATE TABLE fuentes (
    fuente_id      INT AUTO_INCREMENT PRIMARY KEY,
    nombre         VARCHAR(120) NOT NULL,
    institucion    VARCHAR(150) NOT NULL,
    url            VARCHAR(300) NOT NULL,
    fecha_consulta DATE         NOT NULL
);

-- Catálogo de series: una fila por serie (código único)
CREATE TABLE series (
    serie_id          INT AUTO_INCREMENT PRIMARY KEY,
    codigo            VARCHAR(20)  NOT NULL UNIQUE,
    nombre            VARCHAR(180) NOT NULL,
    frecuencia        ENUM('DIARIA','MENSUAL') NOT NULL,
    unidad            VARCHAR(50)  NOT NULL,
    ajuste_estacional VARCHAR(40)  NOT NULL DEFAULT 'NO AJUSTADA',
    fuente_id         INT          NOT NULL,
    CONSTRAINT fk_series_fuente FOREIGN KEY (fuente_id) REFERENCES fuentes (fuente_id),
    CONSTRAINT chk_codigo_no_vacio CHECK (CHAR_LENGTH(codigo) > 0)
);

-- Observaciones históricas: una fila por serie y fecha
CREATE TABLE observaciones (
    observacion_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    serie_id       INT           NOT NULL,
    fecha          DATE          NOT NULL,
    valor          DECIMAL(12,5) NULL,
    CONSTRAINT fk_obs_serie FOREIGN KEY (serie_id) REFERENCES series (serie_id) ON DELETE RESTRICT,
    CONSTRAINT uq_serie_fecha UNIQUE (serie_id, fecha),   -- evita duplicados y sirve de índice
    INDEX idx_fecha (fecha),                              -- filtros y uniones por fecha
    CONSTRAINT chk_valor_no_negativo CHECK (valor IS NULL OR valor >= 0)
);

-- Modelos de estimación registrados
CREATE TABLE modelos (
    modelo_id      INT AUTO_INCREMENT PRIMARY KEY,
    nombre         VARCHAR(120) NOT NULL UNIQUE,
    tipo           VARCHAR(60)  NOT NULL,
    descripcion    TEXT,
    fecha_creacion DATE         NOT NULL,
    estado         ENUM('EN_PRUEBA','ACTIVO','INACTIVO') NOT NULL DEFAULT 'EN_PRUEBA'
);

-- Predicciones: vinculadas al modelo que las produjo y a la serie estimada
CREATE TABLE predicciones (
    prediccion_id  BIGINT AUTO_INCREMENT PRIMARY KEY,
    modelo_id      INT           NOT NULL,
    serie_id       INT           NOT NULL,
    fecha_origen   DATE          NOT NULL,
    fecha_objetivo DATE          NOT NULL,
    valor_estimado DECIMAL(12,5) NOT NULL,
    valor_real     DECIMAL(12,5) NULL,
    CONSTRAINT fk_pred_modelo FOREIGN KEY (modelo_id) REFERENCES modelos (modelo_id),
    CONSTRAINT fk_pred_serie  FOREIGN KEY (serie_id)  REFERENCES series (serie_id),
    CONSTRAINT uq_pred UNIQUE (modelo_id, serie_id, fecha_origen, fecha_objetivo),
    CONSTRAINT chk_fechas_pred CHECK (fecha_objetivo > fecha_origen),
    INDEX idx_pred_fechas (fecha_origen, fecha_objetivo)
);

-- Métricas de evaluación por modelo, serie y conjunto (PRUEBA, VALIDACION, ...)
CREATE TABLE metricas_modelo (
    metrica_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    modelo_id        INT          NOT NULL,
    serie_id         INT          NOT NULL,
    fecha_evaluacion DATE         NOT NULL,
    conjunto         VARCHAR(20)  NOT NULL,
    mae              DECIMAL(14,6) NULL,
    rmse             DECIMAL(14,6) NULL,
    r2               DECIMAL(10,6) NULL,
    CONSTRAINT fk_met_modelo FOREIGN KEY (modelo_id) REFERENCES modelos (modelo_id),
    CONSTRAINT fk_met_serie  FOREIGN KEY (serie_id)  REFERENCES series (serie_id),
    CONSTRAINT uq_metrica UNIQUE (modelo_id, serie_id, fecha_evaluacion, conjunto),
    CONSTRAINT chk_mae  CHECK (mae  IS NULL OR mae  >= 0),
    CONSTRAINT chk_rmse CHECK (rmse IS NULL OR rmse >= 0)
);
