-- =============================================================================
-- 02_catalogos.sql
-- Carga los catálogos iniciales: fuente, series y modelo.
-- Tras ejecutar 01_esquema.sql en una base recién creada, los identificadores
-- quedan así: DGS10 = 1, DGS2 = 2, FEDFUNDS = 3.
-- Ejecutar:  mysql -u root -p < sql/02_catalogos.sql
-- =============================================================================

USE mercado_tasas;

INSERT INTO fuentes (nombre, institucion, url, fecha_consulta)
VALUES ('Federal Reserve Economic Data (FRED)',
        'Federal Reserve Bank of St. Louis',
        'https://fred.stlouisfed.org/',
        CURRENT_DATE());

INSERT INTO series (codigo, nombre, frecuencia, unidad, ajuste_estacional, fuente_id) VALUES
('DGS10',    'Rendimiento del Treasury de Estados Unidos a 10 años', 'DIARIA',  'Porcentaje', 'NO AJUSTADA', 1),
('DGS2',     'Rendimiento del Treasury de Estados Unidos a 2 años',  'DIARIA',  'Porcentaje', 'NO AJUSTADA', 1),
('FEDFUNDS', 'Tasa efectiva de fondos federales',                    'MENSUAL', 'Porcentaje', 'NO AJUSTADA', 1);

INSERT INTO modelos (nombre, tipo, descripcion, fecha_creacion, estado) VALUES
('Regresión lineal con rezagos', 'REGRESION',
 'Modelo introductorio para estimar DGS10 con observaciones rezagadas.',
 CURRENT_DATE(), 'EN_PRUEBA');
