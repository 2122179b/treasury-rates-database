<div align="center">

# Base de Datos de Tasas del Tesoro de EE. UU.

Diseño, implementación y análisis de una base de datos relacional para series de tasas de interés, con un modelo predictivo introductorio.

![MySQL](https://img.shields.io/badge/MySQL-8.0%2B-4479A1?logo=mysql&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-regresión-F7931E?logo=scikitlearn&logoColor=white)
![License](https://img.shields.io/badge/licencia-MIT-green)

[Documento teórico](docs/documento_teorico.md) · [Diagrama relacional](docs/diagrama.dbml) · [Consultas SQL](sql/04_consultas.sql)

</div>

---

## Descripción general

Este proyecto organiza series financieras de la Reserva Federal de St. Louis en una base de datos relacional. El objetivo es que cada dato pueda rastrearse hasta su fuente, validarse mediante restricciones de integridad y consultarse con SQL. Sobre esa base se construye un modelo de regresión lineal con rezagos que estima el rendimiento del bono del Tesoro a diez años.

El trabajo es académico. No constituye asesoría financiera ni un modelo validado para decisiones de inversión.

## Resumen del proyecto

| Elemento | Descripción |
|---|---|
| Problema | Organizar series de tasas de interés para consultarlas, validarlas y analizarlas. |
| Fuente | Federal Reserve Economic Data (FRED), Federal Reserve Bank of St. Louis. |
| Series | `DGS10` (rendimiento a 10 años), `DGS2` (rendimiento a 2 años) y `FEDFUNDS` (tasa de fondos federales). |
| Periodo | 2 de enero de 2015 al 30 de noviembre de 2026. |
| Motor de base de datos | MySQL 8.0 o superior, con claves, restricciones, índices, vistas, transacciones y procedimientos. |
| Consultas | 18 consultas DML con JOIN, CTE, subconsultas y funciones de ventana. |
| Modelo | Regresión lineal con rezagos para estimar `DGS10`, evaluada con una partición cronológica. |

## Modelo entidad-relación

El esquema separa los datos en seis tablas. Las fuentes se registran una sola vez y las series las referencian; las observaciones se guardan por serie y fecha. Los modelos, sus predicciones y sus métricas forman un segundo bloque vinculado a las mismas series, de modo que cada predicción puede rastrearse hasta el modelo que la produjo.

```mermaid
erDiagram
    FUENTES ||--o{ SERIES : provee
    SERIES ||--o{ OBSERVACIONES : contiene
    MODELOS ||--o{ PREDICCIONES : genera
    SERIES ||--o{ PREDICCIONES : estima
    MODELOS ||--o{ METRICAS_MODELO : evalua
    SERIES ||--o{ METRICAS_MODELO : mide

    FUENTES {
        int fuente_id PK
        varchar nombre
        varchar institucion
        varchar url
        date fecha_consulta
    }
    SERIES {
        int serie_id PK
        varchar codigo UK
        varchar nombre
        enum frecuencia
        varchar unidad
        int fuente_id FK
    }
    OBSERVACIONES {
        bigint observacion_id PK
        int serie_id FK
        date fecha
        decimal valor
    }
    MODELOS {
        int modelo_id PK
        varchar nombre UK
        varchar tipo
        date fecha_creacion
        enum estado
    }
    PREDICCIONES {
        bigint prediccion_id PK
        int modelo_id FK
        int serie_id FK
        date fecha_origen
        date fecha_objetivo
        decimal valor_estimado
        decimal valor_real
    }
    METRICAS_MODELO {
        bigint metrica_id PK
        int modelo_id FK
        int serie_id FK
        date fecha_evaluacion
        varchar conjunto
        decimal mae
        decimal rmse
        decimal r2
    }
```

## Estructura del repositorio

```text
treasury-rates-database/
├── README.md                      Este archivo
├── LICENSE                        Licencia MIT
├── requirements.txt               Dependencias de Python
├── .gitignore
├── docs/
│   ├── documento_teorico.md       Justificación, marco teórico, diseño y resultados
│   └── diagrama.dbml              Código para visualizar el diagrama en dbdiagram.io
├── sql/
│   ├── 01_esquema.sql             Base de datos, tablas, claves, restricciones e índices
│   ├── 02_catalogos.sql           Fuente, series y modelo iniciales
│   ├── 03_carga_observaciones.sql Observaciones (generado por src/02)
│   ├── 04_consultas.sql           18 consultas DML
│   ├── 05_vistas_indices.sql      Vistas e índices, con verificación del plan de ejecución
│   ├── 06_transacciones.sql       COMMIT, ROLLBACK e integridad referencial
│   └── 07_procedimientos.sql      Procedimientos almacenados
├── src/
│   ├── 01_descarga_fred.py        Descarga las series desde FRED
│   ├── 02_generar_carga_sql.py    Convierte los datos en sentencias INSERT
│   └── 03_modelo_predictivo.py    Entrena el modelo, calcula métricas y opcionalmente guarda en MySQL
├── data/
│   ├── README.md                  Origen de los datos y forma de regenerarlos
│   └── raw/                       Descargas de FRED (generadas por src/01)
├── figures/                       Figuras del modelo (generadas por src/03)
└── outputs/                       Métricas y predicciones en CSV (generadas por src/03)
```

## Requisitos

| Software | Versión mínima | Observaciones |
|---|---|---|
| Python | 3.10 | Incluye `pip`. |
| MySQL Server | 8.0.16 | Versión necesaria para que las restricciones `CHECK` se apliquen. |
| Conexión a internet | — | Requerida para descargar los datos de FRED. |

Las dependencias de Python se encuentran en `requirements.txt`.

## Instalación y ejecución

Ejecuta todos los comandos desde la carpeta raíz del repositorio. El orden importa: primero se crea la estructura, después se cargan los datos y al final se ejecutan las consultas y el modelo.

### Paso 1. Preparar el entorno de Python

Windows (PowerShell):

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
```

macOS o Linux:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
```

### Paso 2. Crear la base de datos y los catálogos

```bash
mysql -u root -p < sql/01_esquema.sql
mysql -u root -p < sql/02_catalogos.sql
```

El primer script elimina y vuelve a crear la base `mercado_tasas`, así que úsalo solo en una instalación limpia o cuando quieras reiniciar los datos.

### Paso 3. Descargar los datos y generar la carga

```bash
python src/01_descarga_fred.py
python src/02_generar_carga_sql.py
```

El primer script guarda dos archivos en `data/raw/`: una copia con la fecha de consulta, que conserva la descarga original, y una copia `fred_latest.csv` que usan los demás scripts. El segundo convierte esos datos en sentencias `INSERT` dentro de `sql/03_carga_observaciones.sql`.

### Paso 4. Cargar las observaciones

```bash
mysql -u root -p < sql/03_carga_observaciones.sql
```

### Paso 5. Ejecutar consultas, vistas, transacciones y procedimientos

```bash
mysql -u root -p mercado_tasas < sql/04_consultas.sql
mysql -u root -p mercado_tasas < sql/05_vistas_indices.sql
mysql -u root -p mercado_tasas < sql/06_transacciones.sql
mysql -u root -p mercado_tasas < sql/07_procedimientos.sql
```

### Paso 6. Entrenar el modelo

```bash
# Genera figuras y archivos CSV en outputs/ y figures/
python src/03_modelo_predictivo.py

# Además guarda el modelo, las predicciones y las métricas en MySQL
# Antes define la contraseña si tu usuario la tiene:
#   Windows (PowerShell): $env:MYSQL_PASSWORD="tu_contraseña"
#   macOS/Linux:          export MYSQL_PASSWORD="tu_contraseña"
python src/03_modelo_predictivo.py --mysql
```

Las rutas del código son relativas a la carpeta del repositorio, así que el proyecto funciona en cualquier equipo sin editar el código.

## Consultas destacadas

Las 18 consultas de `sql/04_consultas.sql` cubren desde un catálogo básico hasta análisis de ventana. Estas son las que mejor muestran las técnicas utilizadas:

| No. | Pregunta que responde | Técnica SQL |
|---|---|---|
| 02 | ¿De qué fuente proviene cada serie? | `JOIN` |
| 03 | ¿Cuántas observaciones tiene cada serie, incluidas las que no tengan datos? | `LEFT JOIN` con `GROUP BY` |
| 06 | ¿Cómo ha evolucionado el promedio anual de DGS10? | Agregación por año |
| 10 | ¿Cuál es el diferencial DGS10 − DGS2 en fechas comunes? | Autojoin sobre `observaciones` |
| 11 | ¿Qué porcentaje de días la curva estuvo invertida? | CTE y `SUM` condicional |
| 13 | ¿Qué tan lejos estuvo cada predicción del valor real? | Expresiones y `ORDER BY` |
| 17 | ¿Cuál es el promedio móvil de 30 días? | Función de ventana |
| 18 | ¿Qué años fueron más volátiles? | `STDDEV_SAMP` y `RANK()` |

## Resultados del modelo

El modelo se ajustó con el 80 % más antiguo de los datos y se evaluó en el 20 % más reciente, sin mezclar fechas. Así se evita usar información futura para predecir el pasado.

| Indicador | Resultado | Interpretación |
|---|---|---|
| Observaciones válidas | 2,977 | Registros disponibles después de crear los rezagos. |
| Entrenamiento / prueba | 2,381 / 596 | Partición cronológica 80 % / 20 %. |
| MAE | 0.039188 | Error absoluto medio, en puntos porcentuales. |
| RMSE | 0.049690 | Error cuadrático medio, en puntos porcentuales. Penaliza más los errores grandes. |
| R² | 0.976674 | Proporción de la variación explicada dentro del conjunto de prueba. |

Un R² alto describe el ajuste dentro del periodo analizado. No garantiza precisión en fechas futuras.

## Limitaciones

- Los datos son históricos y corresponden a un solo mercado, el de Estados Unidos.
- El modelo es lineal e introductorio. No incorpora inflación, política monetaria ni expectativas de mercado.
- FRED puede revisar observaciones pasadas, por lo que las cifras pueden cambiar con el tiempo.
- La evaluación usa una sola partición cronológica; no mide la estabilidad del modelo en distintos regímenes de mercado.

## Autoría académica

- **Estudiante:** Diana Berenice Jeronimo Douglas
- **Profesor:** Víctor Bejar Tinoco
- **Asignatura:** Administración y Manejo de Bases de Datos
- **Institución:** Universidad Michoacana de San Nicolás de Hidalgo (UMSNH), Facultad de Actuaría y Ciencia de Datos

## Fuentes de datos

Board of Governors of the Federal Reserve System. Series DGS10, DGS2 y FEDFUNDS. Federal Reserve Bank of St. Louis, FRED: [https://fred.stlouisfed.org/](https://fred.stlouisfed.org/)

Si utilizas este repositorio, cita la fuente original de los datos y conserva las advertencias sobre el alcance académico del modelo.

## Licencia

Distribuido bajo licencia MIT. Consulta el archivo [LICENSE](LICENSE).
