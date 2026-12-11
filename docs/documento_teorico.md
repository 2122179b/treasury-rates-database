# Base de Datos para Modelos de Predicción del Mercado

## Diseño e implementación de un sistema para el análisis y estimación de tasas de interés

**Asignatura:** Administración y Manejo de Bases de Datos
**Alumna:** Diana Berenice Jeronimo Douglas
**Profesor:** Víctor Bejar Tinoco
**Institución:** Universidad Michoacana de San Nicolás de Hidalgo, Facultad de Actuaría y Ciencia de Datos
**Lugar y fecha:** Morelia, Michoacán, 30 de noviembre de 2026

---

## Resumen

Este trabajo diseña e implementa una base de datos relacional para organizar series de tasas de interés del mercado de bonos del Gobierno de Estados Unidos, publicadas por la Reserva Federal de St. Louis en FRED. La variable principal es `DGS10` (rendimiento a diez años); se incorporan `DGS2` como comparación y `FEDFUNDS` como referencia mensual. El proyecto integra diseño relacional, normalización, restricciones de integridad, 18 consultas SQL, índices, vistas, transacciones y procedimientos almacenados, además de un ejercicio estadístico y de regresión en Python. La base almacena 6,099 observaciones históricas y 596 predicciones de un modelo de regresión lineal con rezagos.

---

## 1. Introducción

Una parte importante de las decisiones económicas y financieras se apoya en información que se genera de forma continua. Las tasas de interés, los precios de activos y los indicadores económicos cambian con el tiempo y producen grandes volúmenes de registros. Para analizarlos de forma confiable, primero deben almacenarse, organizarse y validarse.

El trabajo no pretende construir un sistema profesional de inversión. Su propósito es mostrar cómo los conocimientos de bases de datos pueden organizar información económica y apoyar un modelo sencillo de estimación.

---

## 2. Planteamiento del problema

Los datos financieros suelen estar dispersos en archivos y servicios distintos, con frecuencias, unidades y fechas de publicación diferentes. Si se descargan y analizan sin una estructura definida:

- Se dificulta verificar **de dónde** provienen los datos.
- Se vuelven difíciles de detectar las **observaciones faltantes**.
- No es posible **reproducir** los cálculos con certeza.

Se necesita una estructura que registre las series, su fuente, sus observaciones, los modelos, las predicciones y las métricas de evaluación, de forma que cada resultado pueda rastrearse hasta su origen.

---

## 3. Justificación

El proyecto es pertinente porque relaciona la administración de información con el análisis de variables financieras. Las tasas de interés influyen en:

- El costo del crédito.
- La valuación de instrumentos de renta fija.
- Las decisiones de ahorro e inversión.
- El descuento de flujos y la valuación de obligaciones en la práctica actuarial.

Una base ordenada facilita comparar periodos y estudiar cambios. Sin embargo, por sí sola **no garantiza** que una predicción sea correcta: la calidad del modelo depende también de la calidad de los datos y de la metodología.

---

## 4. Objetivos

### 4.1 Objetivo general

Diseñar e implementar una base de datos relacional que permita almacenar, consultar y analizar series históricas de tasas de interés, y utilizar la información organizada para desarrollar un ejercicio básico de predicción.

### 4.2 Objetivos específicos

1. Identificar una fuente pública y documentar la procedencia de las series.
2. Diseñar un modelo entidad-relación con tablas relacionadas y normalizadas.
3. Implementar claves primarias, claves foráneas y restricciones de integridad.
4. Realizar al menos quince consultas SQL para explorar y resumir los datos.
5. Aplicar estadística descriptiva y visualizar el comportamiento de las tasas.
6. Construir una regresión lineal introductoria y evaluar sus errores.
7. Documentar índices, vistas y transacciones.

---

## 5. Marco teórico

### 5.1 Administración de bases de datos

Una base de datos es una colección organizada de información relacionada. Un sistema gestor de bases de datos (SGBD) permite crear estructuras, insertar, actualizar, consultar y controlar el acceso a los datos. En este trabajo se utiliza el **modelo relacional**, donde la información se organiza en tablas y las relaciones se establecen mediante claves.

### 5.2 Modelo relacional y normalización

- **Clave primaria (PK):** identifica de manera única cada registro.
- **Clave foránea (FK):** conecta una tabla con otra y mantiene la **integridad referencial**.
- **Normalización:** proceso para reducir redundancias y anomalías de inserción, actualización y borrado.

| Forma normal | Condición |
|---|---|
| **1FN** | Todos los atributos contienen valores atómicos. |
| **2FN** | Está en 1FN y no hay dependencias parciales respecto de una clave compuesta. |
| **3FN** | Está en 2FN y no hay dependencias transitivas entre atributos que no son clave. |

### 5.3 Tasas de interés y mercado de bonos

Un bono es un instrumento de deuda. Su rendimiento resume la tasa que el mercado exige para mantener un título bajo determinadas condiciones.

- **DGS10:** rendimiento de los valores del Tesoro a diez años. Se publica en porcentaje, con frecuencia diaria y sin ajuste estacional.
- **DGS2:** rendimiento a dos años, con las mismas características.
- **FEDFUNDS:** tasa efectiva de fondos federales. Su serie principal es mensual.

El **diferencial** `DGS10 − DGS2` se estudia en análisis macrofinanciero. Cuando es negativo, el rendimiento a dos años supera al de diez años (curva invertida). Este indicador no debe usarse por sí solo para anticipar una recesión.

### 5.4 Estadística y predicción

La estadística descriptiva resume la información mediante promedios, mínimos, máximos y medidas de dispersión. La **correlación** mide asociación lineal, pero **no demuestra causalidad**. La **regresión lineal** modela la relación entre una variable dependiente y una o más explicativas. En series temporales es indispensable respetar el orden cronológico al separar entrenamiento y prueba; de lo contrario, se usa información futura para predecir el pasado.

---

## 6. Fuente y descripción de los datos

La fuente es **Federal Reserve Economic Data (FRED)**, plataforma del Federal Reserve Bank of St. Louis. Las series se descargan en formato CSV mediante `src/01_descarga_fred.py`.

| Código | Variable | Frecuencia | Uso |
|---|---|---|---|
| `DGS10` | Rendimiento del Treasury a 10 años | Diaria | Variable principal |
| `DGS2` | Rendimiento del Treasury a 2 años | Diaria | Comparación y diferencial |
| `FEDFUNDS` | Tasa efectiva de fondos federales | Mensual | Contexto monetario (análisis separado) |

**Metodología de datos:**

1. Descargar las series desde FRED.
2. Conservar la descarga original y documentar la fecha de consulta.
3. Limpiar valores faltantes y convertir las columnas a numéricas.
4. Analizar `DGS10` y `DGS2` en fechas comunes. **No se combina `FEDFUNDS` (mensual) con series diarias sin una agregación explícita.**
5. Crear tablas para fuentes, series, observaciones, modelos, predicciones y métricas.
6. Cargar los registros históricos en `observaciones`.

---

## 7. Diseño conceptual y lógico

El diseño separa los datos de **procedencia** (fuentes), el **catálogo de series**, las **observaciones**, los **modelos**, las **predicciones** y las **métricas**. Así, los datos de una fuente no se repiten en cada observación, y cada predicción puede vincularse tanto a su serie como al modelo que la produjo.

| Tabla | Contenido | Clave primaria | Claves foráneas |
|---|---|---|---|
| `fuentes` | Plataforma, institución, URL y fecha de consulta | `fuente_id` | — |
| `series` | Código, nombre, frecuencia, unidad y ajuste | `serie_id` | `fuente_id` |
| `observaciones` | Valor de una serie en una fecha | `observacion_id` | `serie_id` |
| `modelos` | Nombre, tipo, descripción, fecha y estado | `modelo_id` | — |
| `predicciones` | Fechas de origen y objetivo, valor estimado y real | `prediccion_id` | `modelo_id`, `serie_id` |
| `metricas_modelo` | MAE, RMSE y R² por modelo, serie y conjunto | `metrica_id` | `modelo_id`, `serie_id` |

El diagrama entidad-relación está en el README y el código para dbdiagram.io en `docs/diagrama.dbml`.

### 7.1 Normalización

El esquema alcanza la **tercera forma normal** bajo el supuesto de que cada tabla tiene una clave primaria simple, o una clave compuesta identificada por restricciones `UNIQUE`, y que los atributos no clave describen únicamente la entidad identificada por esa clave.

- El **código de serie** es único (`UNIQUE`), por lo que `nombre`, `frecuencia` y `unidad` dependen solo de `serie_id`.
- La **combinación serie-fecha** es única en `observaciones` (`uq_serie_fecha`).
- La información de la institución se guarda en `fuentes` y se referencia desde `series`, evitando repetirla en cada observación.

---

## 8. Implementación física en MySQL

La implementación está en la carpeta `sql/`, en el orden de ejecución indicado en el README.

- **Creación de tablas** (`01_esquema.sql`): tipos de dato adecuados (`DECIMAL(12,5)` para valores, `DATE` para fechas, `ENUM` para estados), claves primarias con `AUTO_INCREMENT`, claves foráneas con nombre explícito y restricciones `CHECK`.
- **Catálogos** (`02_catalogos.sql`): fuente, series y modelo inicial.
- **Carga** (`03_carga_observaciones.sql`): generada por código a partir de los datos descargados, en lotes de 400 filas.

### 8.1 Integridad

| Tipo | Mecanismo | Ejemplo |
|---|---|---|
| De entidad | `PRIMARY KEY`, `UNIQUE` | No pueden existir dos series con el mismo código. |
| Referencial | `FOREIGN KEY` | No puede insertarse una observación con una serie inexistente. |
| De dominio | `CHECK`, `ENUM` | La frecuencia solo puede ser `DIARIA` o `MENSUAL`; `fecha_objetivo` debe ser posterior a `fecha_origen`. |

Se demuestra el rechazo de una violación en `06_transacciones.sql` (caso 3).

---

## 9. Consultas SQL

El archivo `sql/04_consultas.sql` contiene 18 consultas DML:

| No. | Objetivo | Técnica |
|---|---|---|
| 01 | Catálogo de series | `SELECT`, `ORDER BY` |
| 02 | Fuente de cada serie | `JOIN` |
| 03 | Observaciones por serie | `LEFT JOIN`, `GROUP BY` |
| 04 | Cobertura temporal | `MIN`, `MAX`, `COUNT` |
| 05 | Últimas 15 observaciones de DGS10 | `LIMIT` |
| 06 | Promedio anual de DGS10 | Agregación por año |
| 07 | Mínimo y máximo anual de DGS10 | Agregación por año |
| 08 | Días con DGS10 superior a 4 % | Filtro y agregación |
| 09 | Promedio mensual de DGS10 | `DATE_FORMAT` |
| 10 | Diferencial DGS10 − DGS2 | Autojoin sobre `observaciones` |
| 11 | Porcentaje de días con curva invertida | CTE y `SUM` condicional |
| 12 | Métricas por modelo | Tres tablas unidas |
| 13 | Predicción frente a valor real | Expresiones y `ABS` |
| 14 | Predicciones por modelo | `LEFT JOIN` |
| 15 | Resumen general | Subconsultas escalares |
| 16 | Error absoluto medio por mes | Agregación sobre predicciones |
| 17 | Promedio móvil de 30 días | Función de ventana |
| 18 | Años ordenados por volatilidad | `STDDEV_SAMP`, `RANK()` |


---

## 10. Optimización, vistas e índices

- **Índices.** `uq_serie_fecha (serie_id, fecha)` acelera los filtros por serie y por rango de fechas. `idx_fecha` acelera filtros y uniones solo por fecha. `idx_pred_fechas (fecha_origen, fecha_objetivo)` acelera la evaluación de predicciones. El archivo `05_vistas_indices.sql` muestra cómo verificar el uso de índices con `EXPLAIN`.
- **Vistas.** `vw_resumen_serie` y `vw_resumen_modelo` simplifican consultas recurrentes. `vw_resumen_modelo` usa subconsultas en lugar de joins, para no duplicar filas al combinar predicciones y métricas.
- **Procedimientos.** `sp_estadisticas_periodo` calcula estadísticas de una serie en un intervalo de fechas, y `sp_ultimo_valor` devuelve la observación más reciente.

---

## 11. Transacciones

Una transacción agrupa operaciones que deben ocurrir completas o no ocurrir. En `06_transacciones.sql` se demuestran:

1. **COMMIT:** una evaluación de validación se confirma y queda registrada.
2. **ROLLBACK:** un registro de prueba se inserta, se verifica dentro de la transacción y se revierte; al consultar después, ya no existe.
3. **Integridad:** una inserción con clave foránea inexistente es rechazada por MySQL.

En el script de Python, la persistencia del modelo se hace dentro de una sola transacción: si falla cualquier inserción, se ejecuta `ROLLBACK` y no queda información a medias.

---

## 12. Análisis estadístico y modelo predictivo

### 12.1 Estadística descriptiva

Se calcularon promedio, mínimo, máximo y correlación entre las tasas. La correlación de Pearson es

$$r = \frac{\text{cov}(X, Y)}{s_X \cdot s_Y}$$

Su valor está entre −1 y 1. Un valor cercano a 1 indica asociación lineal positiva, cercano a −1 asociación negativa, y cercano a cero, ausencia de asociación lineal marcada. **No implica causalidad.**

### 12.2 Diferencial de tasas

$$D_t = \text{DGS10}_t - \text{DGS2}_t$$

Un diferencial negativo significa que, en esa fecha, el rendimiento a dos años fue mayor que el de diez años.

### 12.3 Regresión lineal con rezagos

Se usa `DGS10` como variable objetivo y valores pasados de `DGS10` y `DGS2` como explicativas:

$$\text{DGS10}_t = \beta_0 + \beta_1\,\text{DGS10}_{t-1} + \beta_2\,\text{DGS10}_{t-5} + \beta_3\,\text{DGS2}_{t-1} + \beta_4\,(\text{DGS10}-\text{DGS2})_{t-1} + \varepsilon_t$$

- Se separa **cronológicamente** el primer 80 % de los registros para entrenamiento y el 20 % final para prueba.
- El diferencial se calcula con valores **rezagados** para no incorporar información futura.

### 12.4 Métricas de evaluación

$$\text{MAE} = \frac{1}{n} \sum_{i=1}^{n} \left| y_i - \hat{y}_i \right|$$

$$\text{RMSE} = \sqrt{\frac{1}{n} \sum_{i=1}^{n} \left( y_i - \hat{y}_i \right)^2}$$

$$R^2 = 1 - \frac{\sum (y_i - \hat{y}_i)^2}{\sum (y_i - \bar{y})^2}$$

MAE y RMSE miden el tamaño del error en **puntos porcentuales**. RMSE penaliza con más fuerza los errores grandes. R² compara el ajuste con una referencia basada en la media; un valor alto **no garantiza** capacidad predictiva fuera de muestra.

---

## 13. Resultados

| Indicador | Resultado |
|---|---|
| Periodo descargado | 2 de enero de 2015 al 30 de noviembre de 2026 |
| Observaciones válidas del modelo | 2,977 |
| Entrenamiento | 2,381 |
| Prueba | 596 |
| Predicciones almacenadas | 596 |
| Observaciones históricas en la base | 6,099 |
| MAE (prueba) | 0.039188 |
| RMSE (prueba) | 0.049690 |
| R² (prueba) | 0.976674 |

Las predicciones siguen de cerca los valores reales en el conjunto de prueba. Sin embargo, el R² elevado describe el ajuste dentro del periodo analizado y **no debe interpretarse como garantía de precisión futura ni como un porcentaje de aciertos**.

---

## 14. Limitaciones

- El modelo lineal es introductorio y no incorpora todas las variables que influyen en las tasas.
- Los rendimientos cambian por decisiones de política monetaria, inflación esperada, crecimiento, oferta y demanda de bonos, incertidumbre y acontecimientos internacionales.
- La partición es cronológica pero única; no se evalúa la estabilidad del modelo en distintos regímenes de mercado.
- FRED puede revisar observaciones históricas, por lo que las cifras pueden cambiar con el tiempo.
- El modelo **no constituye asesoría financiera**; es un análisis descriptivo y didáctico.

---

## 15. Aplicación en Actuaría y Ciencia de Datos

Organizar las series de tasas de interés ayuda a comprender el riesgo financiero, analizar instrumentos de renta fija, comparar escenarios y definir supuestos para modelos actuariales. Las tasas son esenciales para **descontar flujos de efectivo** y evaluar obligaciones financieras, como reservas o compromisos de pago a largo plazo.

En Ciencia de Datos, el proyecto permite practicar el ciclo completo de trabajo con información temporal: adquisición, limpieza, almacenamiento, consulta, visualización y modelado.

---

## 16. Conclusiones

El proyecto muestra que la administración de bases de datos es una etapa fundamental del análisis financiero. Antes de aplicar un modelo predictivo es necesario conocer la fuente, la estructura, la frecuencia y la calidad de los datos.

El diseño relacional conserva la procedencia de las series, evita duplicidades y vincula observaciones con modelos y métricas. Las restricciones de integridad, las transacciones y los índices hacen que la información sea confiable y eficiente de consultar. La regresión lineal ofrece una primera aproximación, pero sus resultados deben interpretarse con precisión y con sus limitaciones en mente.

La base de datos almacenó 6,099 observaciones y 596 predicciones asociadas a un modelo de regresión lineal con rezagos. Todos los resultados corresponden a los datos y al periodo utilizados, que describen un solo mercado.

---

## 17. Referencias

- Board of Governors of the Federal Reserve System. (s. f.). *Market yield on U.S. Treasury securities at 10-year constant maturity, quoted on an investment basis (DGS10)*. Federal Reserve Bank of St. Louis, FRED. https://fred.stlouisfed.org/series/DGS10
- Board of Governors of the Federal Reserve System. (s. f.). *Market yield on U.S. Treasury securities at 2-year constant maturity, quoted on an investment basis (DGS2)*. Federal Reserve Bank of St. Louis, FRED. https://fred.stlouisfed.org/series/DGS2
- Board of Governors of the Federal Reserve System. (s. f.). *Federal funds effective rate (FEDFUNDS)*. Federal Reserve Bank of St. Louis, FRED. https://fred.stlouisfed.org/series/FEDFUNDS
- Federal Reserve Bank of St. Louis. (s. f.). *FRED: Federal Reserve Economic Data*. https://fred.stlouisfed.org/
- Oracle. (s. f.). *MySQL 8.0 Reference Manual*. https://dev.mysql.com/doc/refman/8.0/en/
- scikit-learn developers. (s. f.). *LinearRegression*. https://scikit-learn.org/stable/modules/generated/sklearn.linear_model.LinearRegression.html

---

## Anexo: ejecución

Los pasos completos están en el [README](../README.md). Los scripts son:

| Archivo | Función |
|---|---|
| `src/01_descarga_fred.py` | Descarga las series desde FRED |
| `src/02_generar_carga_sql.py` | Genera la carga SQL de observaciones |
| `src/03_modelo_predictivo.py` | Entrena el modelo, calcula métricas y, opcionalmente, guarda en MySQL |
