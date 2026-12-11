# Datos

## Origen

| Serie | Descripción | Frecuencia | Fuente |
|---|---|---|---|
| `DGS10` | Rendimiento de los valores del Tesoro de EE. UU. a 10 años (*constant maturity*) | Diaria | FRED |
| `DGS2` | Rendimiento de los valores del Tesoro de EE. UU. a 2 años | Diaria | FRED |
| `FEDFUNDS` | Tasa efectiva de fondos federales | Mensual | FRED |

Endpoint utilizado por `src/01_descarga_fred.py`:

```
https://fred.stlouisfed.org/graph/fredgraph.csv?id=<CODIGO>&cosd=2015-01-01
```

## Cómo regenerar los datos

```bash
python src/01_descarga_fred.py
```

Esto crea:

- `raw/fred_<fecha>.csv`: copia con la fecha de consulta, para conservar la descarga original.
- `raw/fred_latest.csv`: copia que usan los demás scripts.

Los datos se publican en porcentaje anual. Los valores faltantes (días festivos) se marcan como `.` en FRED y se tratan como nulos.

## Tamaño

Los archivos ocupan menos de 1 MB, por lo que pueden incluirse directamente en el repositorio.
