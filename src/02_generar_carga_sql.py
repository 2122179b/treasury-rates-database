"""
Convierte data/raw/fred_latest.csv en sql/03_carga_observaciones.sql.

Los identificadores de serie deben coincidir con el catálogo de sql/02_catalogos.sql:
    DGS10 = 1, DGS2 = 2, FEDFUNDS = 3

Ejecución (desde la raíz del repositorio):
    python src/02_generar_carga_sql.py
"""

from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
ENTRADA = ROOT / "data" / "raw" / "fred_latest.csv"
SALIDA = ROOT / "sql" / "03_carga_observaciones.sql"

SERIE_IDS = {"DGS10": 1, "DGS2": 2, "FEDFUNDS": 3}
TAMANIO_LOTE = 400  # filas por sentencia INSERT


def generar_sql() -> None:
    datos = pd.read_csv(ENTRADA, parse_dates=["fecha"])
    lineas = [
        "-- Carga de observaciones generada automáticamente desde FRED.",
        "USE mercado_tasas;",
        "",
    ]

    for codigo, serie_id in SERIE_IDS.items():
        serie = datos[["fecha", codigo]].dropna()
        filas = [
            f"({serie_id}, '{fecha:%Y-%m-%d}', {valor:.5f})"
            for fecha, valor in zip(serie["fecha"], serie[codigo])
        ]
        lineas.append(f"-- {codigo}: {len(filas)} observaciones")
        for inicio in range(0, len(filas), TAMANIO_LOTE):
            lote = filas[inicio:inicio + TAMANIO_LOTE]
            lineas.append("INSERT INTO observaciones (serie_id, fecha, valor) VALUES")
            lineas.append(",\n".join(lote) + ";")
            lineas.append("")

    SALIDA.write_text("\n".join(lineas), encoding="utf-8")
    print(f"Archivo generado: {SALIDA}")


if __name__ == "__main__":
    generar_sql()
