"""
Descarga las series DGS10, DGS2 y FEDFUNDS desde FRED (Federal Reserve Bank of St. Louis).
No requiere API key: usa el endpoint CSV público de FRED.

Salidas (en data/raw/):
    fred_<AAAA-MM-DD>.csv   copia con la fecha de consulta (conserva la descarga original)
    fred_latest.csv         copia que usan los demás scripts

Ejecución (desde la raíz del repositorio):
    python src/01_descarga_fred.py
"""

from datetime import date
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = ROOT / "data" / "raw"

SERIES = ["DGS10", "DGS2", "FEDFUNDS"]
INICIO = "2015-01-01"
URL_BASE = "https://fred.stlouisfed.org/graph/fredgraph.csv"


def descargar_serie(codigo: str, inicio: str = INICIO) -> pd.Series:
    """Descarga una serie de FRED y devuelve una Serie indexada por fecha."""
    url = f"{URL_BASE}?id={codigo}&cosd={inicio}"
    df = pd.read_csv(url, na_values=".")       # FRED marca faltantes con "."
    columna_fecha = df.columns[0]
    df[columna_fecha] = pd.to_datetime(df[columna_fecha])
    serie = pd.to_numeric(df.set_index(columna_fecha).iloc[:, 0], errors="coerce")
    serie.name = codigo
    return serie


def main() -> None:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    tabla = pd.concat([descargar_serie(c) for c in SERIES], axis=1)
    tabla.index.name = "fecha"

    fecha_consulta = date.today().isoformat()
    respaldo = RAW_DIR / f"fred_{fecha_consulta}.csv"
    ultima = RAW_DIR / "fred_latest.csv"
    tabla.to_csv(respaldo)
    tabla.to_csv(ultima)

    print(f"Descarga completa: {len(tabla)} filas entre {tabla.index.min():%Y-%m-%d} "
          f"y {tabla.index.max():%Y-%m-%d}")
    print(f"Archivo de respaldo: {respaldo}")


if __name__ == "__main__":
    main()
