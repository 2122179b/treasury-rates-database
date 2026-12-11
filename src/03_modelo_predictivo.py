"""
Regresión lineal con rezagos para estimar DGS10 (rendimiento del Treasury a 10 años).

Pasos:
  1. Lee data/raw/fred_latest.csv y calcula el diferencial DGS10 - DGS2.
  2. Construye variables rezagadas usando solo información pasada (sin fuga de datos).
  3. Separa cronológicamente 80 % entrenamiento y 20 % prueba.
  4. Calcula MAE, RMSE y R² en el conjunto de prueba.
  5. Guarda figuras en figures/ y resultados en outputs/.
  6. Opcional (--mysql): guarda modelo, predicciones y métricas en la base mercado_tasas.

Variables de conexión (solo con --mysql), con valores por omisión:
    MYSQL_HOST=localhost  MYSQL_PORT=3306  MYSQL_USER=root
    MYSQL_PASSWORD=(vacío)  MYSQL_DB=mercado_tasas

Ejecución (desde la raíz del repositorio):
    python src/03_modelo_predictivo.py
    python src/03_modelo_predictivo.py --mysql
"""

import argparse
import os
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from sklearn.linear_model import LinearRegression
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score

ROOT = Path(__file__).resolve().parents[1]
ENTRADA = ROOT / "data" / "raw" / "fred_latest.csv"
FIGURAS = ROOT / "figures"
SALIDAS = ROOT / "outputs"

NOMBRE_MODELO = "Regresión lineal con rezagos"
VARIABLES = ["DGS10_lag1", "DGS10_lag5", "DGS2_lag1", "diferencial_lag1"]
PROPORCION_ENTRENAMIENTO = 0.80


def preparar_datos(datos: pd.DataFrame) -> pd.DataFrame:
    """Limpia las series diarias y construye los rezagos del modelo."""
    d = datos[["DGS10", "DGS2"]].apply(pd.to_numeric, errors="coerce").dropna().copy()
    d["diferencial_10_2"] = d["DGS10"] - d["DGS2"]
    d["DGS10_lag1"] = d["DGS10"].shift(1)
    d["DGS10_lag5"] = d["DGS10"].shift(5)
    d["DGS2_lag1"] = d["DGS2"].shift(1)
    d["diferencial_lag1"] = d["diferencial_10_2"].shift(1)
    return d.dropna()


def entrenar_y_evaluar(d: pd.DataFrame):
    """Ajusta el modelo con el primer 80 % y evalúa en el 20 % final."""
    X, y = d[VARIABLES], d["DGS10"]
    corte = int(len(d) * PROPORCION_ENTRENAMIENTO)
    X_tr, X_te = X.iloc[:corte], X.iloc[corte:]
    y_tr, y_te = y.iloc[:corte], y.iloc[corte:]

    modelo = LinearRegression().fit(X_tr, y_tr)
    estimado = modelo.predict(X_te)

    metricas = {
        "MAE": mean_absolute_error(y_te, estimado),
        "RMSE": float(np.sqrt(mean_squared_error(y_te, estimado))),
        "R2": r2_score(y_te, estimado),
        "n": len(d),
        "entrenamiento": len(X_tr),
        "prueba": len(X_te),
    }
    resultados = pd.DataFrame({"real": y_te, "estimado": estimado}, index=y_te.index)
    return modelo, resultados, metricas


def graficar(d: pd.DataFrame, resultados: pd.DataFrame) -> None:
    """Genera las tres figuras del documento."""
    FIGURAS.mkdir(parents=True, exist_ok=True)
    sns.set_theme(style="whitegrid")

    fig, ax = plt.subplots(figsize=(12, 5))
    ax.plot(d.index, d["DGS10"], label="DGS10 (10 años)")
    ax.plot(d.index, d["DGS2"], label="DGS2 (2 años)")
    ax.set(title="Evolución de rendimientos del Tesoro de EE. UU.",
           ylabel="Porcentaje anual", xlabel="Fecha")
    ax.legend()
    fig.tight_layout()
    fig.savefig(FIGURAS / "figura1_evolucion_tasas.png", dpi=200)
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(7, 5))
    sns.heatmap(d[["DGS10", "DGS2", "diferencial_10_2"]].corr(),
                annot=True, cmap="coolwarm", vmin=-1, vmax=1, ax=ax)
    ax.set_title("Correlación entre tasas y diferencial")
    fig.tight_layout()
    fig.savefig(FIGURAS / "figura2_correlacion.png", dpi=200)
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(12, 5))
    ax.plot(resultados.index, resultados["real"], label="Real")
    ax.plot(resultados.index, resultados["estimado"], label="Estimado")
    ax.set(title="DGS10: valores reales frente a estimaciones",
           ylabel="Porcentaje anual", xlabel="Fecha")
    ax.legend()
    fig.tight_layout()
    fig.savefig(FIGURAS / "figura3_real_estimado.png", dpi=200)
    plt.close(fig)


def guardar_en_mysql(d: pd.DataFrame, resultados: pd.DataFrame, metricas: dict) -> None:
    """Persiste modelo, predicciones y métricas dentro de una sola transacción."""
    import mysql.connector  # importación diferida: solo se necesita con --mysql

    conexion = mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "localhost"),
        port=int(os.getenv("MYSQL_PORT", "3306")),
        user=os.getenv("MYSQL_USER", "root"),
        password=os.getenv("MYSQL_PASSWORD", ""),
        database=os.getenv("MYSQL_DB", "mercado_tasas"),
    )
    cursor = conexion.cursor()
    try:
        # Modelo: inserta o reutiliza el existente (nombre es UNIQUE)
        cursor.execute(
            "INSERT INTO modelos (nombre, tipo, descripcion, fecha_creacion, estado) "
            "VALUES (%s, 'REGRESION', 'Modelo introductorio para estimar DGS10 con "
            "observaciones rezagadas.', CURRENT_DATE(), 'EN_PRUEBA') "
            "ON DUPLICATE KEY UPDATE modelo_id = LAST_INSERT_ID(modelo_id)",
            (NOMBRE_MODELO,),
        )
        modelo_id = cursor.lastrowid

        cursor.execute("SELECT serie_id FROM series WHERE codigo = 'DGS10'")
        serie_id = cursor.fetchone()[0]

        # Fecha de origen = observación anterior a cada fecha objetivo
        origen = pd.Series(d.index, index=d.index).shift(1)
        filas = [
            (modelo_id, serie_id, origen.loc[f].date(), f.date(),
             float(est), float(real))
            for f, est, real in zip(resultados.index, resultados["estimado"],
                                    resultados["real"])
        ]
        cursor.executemany(
            "INSERT INTO predicciones (modelo_id, serie_id, fecha_origen, fecha_objetivo, "
            "valor_estimado, valor_real) VALUES (%s, %s, %s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE valor_estimado = VALUES(valor_estimado), "
            "valor_real = VALUES(valor_real)",
            filas,
        )

        cursor.execute(
            "INSERT INTO metricas_modelo (modelo_id, serie_id, fecha_evaluacion, conjunto, "
            "mae, rmse, r2) VALUES (%s, %s, CURRENT_DATE(), 'PRUEBA', %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE mae = VALUES(mae), rmse = VALUES(rmse), r2 = VALUES(r2)",
            (modelo_id, serie_id, metricas["MAE"], metricas["RMSE"], metricas["R2"]),
        )
        conexion.commit()
        print(f"Guardado en MySQL: {len(filas)} predicciones y 1 evaluación.")
    except Exception:
        conexion.rollback()  # si algo falla, no queda nada a medias
        raise
    finally:
        cursor.close()
        conexion.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Modelo de regresión con rezagos para DGS10.")
    parser.add_argument("--mysql", action="store_true",
                        help="Guardar modelo, predicciones y métricas en MySQL.")
    args = parser.parse_args()

    datos = pd.read_csv(ENTRADA, index_col="fecha", parse_dates=True)
    d = preparar_datos(datos)
    _, resultados, metricas = entrenar_y_evaluar(d)

    SALIDAS.mkdir(parents=True, exist_ok=True)
    resultados.to_csv(SALIDAS / "predicciones_prueba.csv")
    pd.DataFrame([metricas]).to_csv(SALIDAS / "metricas_modelo.csv", index=False)
    graficar(d, resultados)

    print(f"Observaciones válidas: {metricas['n']}  "
          f"(entrenamiento: {metricas['entrenamiento']}, prueba: {metricas['prueba']})")
    print(f"MAE = {metricas['MAE']:.6f}   RMSE = {metricas['RMSE']:.6f}   R² = {metricas['R2']:.6f}")

    if args.mysql:
        guardar_en_mysql(d, resultados, metricas)


if __name__ == "__main__":
    main()
