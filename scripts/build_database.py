"""Build accidents_2024.db (SQLite) from the official DGT microdata file.

Usage:
    python scripts/build_database.py                 # downloads the DGT file into data/
    python scripts/build_database.py path/to/TABLA_ACCIDENTES_24.XLSX
"""
import sqlite3
import sys
import urllib.request
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
DATA_URL = ("https://www.dgt.es/export/sites/web-DGT/.galleries/downloads/dgt-en-cifras/"
            "publicaciones/Ficheros_microdatos_de_accidentalidad_con_victimas/TABLA_ACCIDENTES_24.XLSX")
XLSX = ROOT / "data" / "TABLA_ACCIDENTES_24.XLSX"
DB = ROOT / "accidents_2024.db"

# Original DGT column -> column in this database
COLUMNS = {
    "ID_ACCIDENTE": "accident_id",
    "MES": "month",
    "DIA_SEMANA": "weekday",
    "HORA": "hour",
    "COD_PROVINCIA": "province_code",
    "COD_MUNICIPIO": "municipality_code",
    "ZONA_AGRUPADA": "is_urban",
    "TIPO_VIA": "road_type",
    "TIPO_ACCIDENTE": "accident_type",
    "NUDO": "at_intersection",
    "CONDICION_METEO": "weather",
    "CONDICION_ILUMINACION": "lighting",
    "TOTAL_MU30DF": "killed",
    "TOTAL_HG30DF": "seriously_injured",
    "TOTAL_HL30DF": "slightly_injured",
    "TOTAL_VICTIMAS_30DF": "victims",
    "TOTAL_VEHICULOS": "vehicles",
    "TOT_PEAT_MU30DF": "pedestrians_killed",
    "TOT_BICI_MU30DF": "cyclists_killed",
    "TOT_MOTO_MU30DF": "motorcyclists_killed",
    "TOT_VMP_MU30DF": "e_scooter_killed",
}


def main() -> None:
    xlsx = Path(sys.argv[1]) if len(sys.argv) > 1 else XLSX
    if not xlsx.exists():
        print(f"Downloading {DATA_URL} ...")
        xlsx.parent.mkdir(exist_ok=True)
        urllib.request.urlretrieve(DATA_URL, xlsx)

    raw = pd.read_excel(xlsx, sheet_name="ACCIDENTES_24", usecols=list(COLUMNS))
    df = raw.rename(columns=COLUMNS)[list(COLUMNS.values())]

    # Recode to 1/0 flags: ZONA_AGRUPADA 2 = urban, 1 = interurban; NUDO 1 = intersection, 2 = not
    df["is_urban"] = df["is_urban"].map({2: 1, 1: 0})
    df["at_intersection"] = df["at_intersection"].map({1: 1, 2: 0})
    df = df.astype("Int64").astype(object).where(df.notna(), None)

    DB.unlink(missing_ok=True)
    with sqlite3.connect(DB) as con:
        con.executescript((ROOT / "sql" / "01_schema.sql").read_text(encoding="utf-8"))
        placeholders = ",".join("?" * len(df.columns))
        con.executemany(f"INSERT INTO accidents VALUES ({placeholders})",
                        df.itertuples(index=False, name=None))
    print(f"{DB.name}: {len(df):,} accidents loaded")


if __name__ == "__main__":
    main()
