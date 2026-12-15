# Road Accidents in Madrid: SQL Analysis

SQL analysis of every road accident with victims in Spain in 2024, focused on **Madrid city** and compared with the rest of the country. The data are the official microdata published by Spain's traffic authority (DGT): **101,996 accidents**, one row per accident.

The project loads the raw Excel file into a **SQLite** database with a fact table and six lookup tables, then answers 13 business questions with SQL, from basic filters to CTEs and window functions.

## Key findings

- **Madrid city alone accounts for 9.4% of Spain's accidents with victims (9,570), but only 2.9% of road deaths (52 of 1,785).** Urban accidents are frequent but rarely fatal: the Madrid region has 8.8 deaths per 1,000 accidents, half the Spanish average of 17.5, and ranks 23rd of 25 large provinces.
- **Accidents follow the working day.** They peak at 14:00 and between 18:00 and 20:00, weekdays average 34% more accidents than weekend days, and August drops 28% below the monthly average.
- **Pedestrian hits are the most severe accident type.** They are 11.7% of accidents in Madrid city but cause 25% of all killed or seriously injured victims (161 of 653): 144 serious victims per 1,000 accidents, five times more than rear-end collisions.
- **Night-time accidents are fewer but more serious.** Between 0:00 and 6:00, 10.9% of accidents leave someone killed or seriously injured, more than twice the afternoon rate (4.8%).
- **Rain does not make accidents more severe.** In the Madrid region, accidents in light rain are less often serious (4.0%) than in clear weather (7.2%). A likely reason is that people drive more slowly in rain, although this data cannot show the cause.

![Accidents by hour](images/accidents_by_hour.svg)

![Severity by accident type](images/severity_by_accident_type.svg)

![Severity by time band](images/severity_by_time_band.svg)

![Deaths per 1,000 accidents by province](images/deaths_per_1000_by_province.svg)

## Database

```
accidents (101,996 rows)
├── weekday        → weekdays             (7 rows)
├── province_code  → provinces            (52 rows)
├── accident_type  → accident_types       (20 rows)
├── road_type      → road_types           (14 rows)
├── weather        → weather_conditions   (8 rows)
└── lighting       → lighting_conditions  (7 rows)
```

Each accident has its date (month, weekday, hour), location (province, municipality, urban or interurban road), accident type, conditions (weather, lighting, intersection) and victim counts (killed, seriously injured, slightly injured, plus deaths of pedestrians, cyclists, motorcyclists and e-scooter riders). Victim counts use the official 30-day criterion. The labels come from the DGT data dictionary, translated to English.

Madrid city is selected with its INE municipality code, `municipality_code = 28079`. The dataset has no district field, so the analysis is at city level.

## Questions answered

All queries are in [`sql/02_analysis.sql`](sql/02_analysis.sql).

| # | Question | SQL used |
|---|----------|----------|
| 1 | How many accidents with victims were there in Spain? | `COUNT` |
| 2 | How many in the Madrid region and in Madrid city? | `SUM(CASE WHEN …)` |
| 3 | How many victims in Madrid city, by severity? | `SUM`, `WHERE` |
| 4 | Accidents per month in Madrid city | `GROUP BY`, `ORDER BY` |
| 5 | The five hours with the most accidents | `GROUP BY`, `LIMIT` |
| 6 | Accidents per day of the week | `JOIN` |
| 7 | Provinces with more than 3,000 accidents | `JOIN`, `HAVING` |
| 8 | The five most common accident types and their share | `JOIN`, scalar subquery |
| 9 | Which accident types are the most severe? | ratios, `HAVING` |
| 10 | Are night-time accidents more severe? | `CASE` buckets, `AVG` of a condition |
| 11 | Does the weather matter? | `JOIN`, `AVG` of a condition |
| 12 | Madrid vs Valladolid | conditional aggregates |
| 13 | Deadliest provinces and their share of deaths | CTE, `RANK() OVER`, `SUM() OVER ()` |

Example, question 13:

```sql
WITH by_province AS (
    SELECT
        p.province,
        COUNT(*)                     AS accidents,
        SUM(a.killed)                AS killed,
        SUM(SUM(a.killed)) OVER ()   AS spain_killed
    FROM accidents AS a
    JOIN provinces AS p ON a.province_code = p.province_code
    GROUP BY p.province
)
SELECT
    RANK() OVER (ORDER BY 1.0 * killed / accidents DESC) AS rank,
    province,
    accidents,
    killed,
    ROUND(1000.0 * killed / accidents, 1)                AS killed_per_1000,
    ROUND(100.0 * killed / spain_killed, 1)              AS pct_of_spain_deaths
FROM by_province
WHERE accidents >= 1000
ORDER BY rank
LIMIT 10;
```

| rank | province | accidents | killed | killed_per_1000 | pct_of_spain_deaths |
|---:|---|---:|---:|---:|---:|
| 1 | Granada | 1,319 | 56 | 42.5 | 3.1 |
| 2 | Coruña, A | 1,713 | 55 | 32.1 | 3.1 |
| 3 | Castellón/Castelló | 1,066 | 30 | 28.1 | 1.7 |
| 4 | Zaragoza | 1,599 | 44 | 27.5 | 2.5 |
| 5 | Almería | 1,503 | 40 | 26.6 | 2.2 |

## How to run it

```bash
pip install -r requirements.txt
python scripts/build_database.py   # downloads the DGT file and creates accidents_2024.db
python scripts/make_charts.py      # redraws the charts in images/
```

Then open `accidents_2024.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) or run the queries with `sqlite3 accidents_2024.db < sql/02_analysis.sql`. The window functions in question 13 need SQLite 3.25 or later.

## Project structure

```
├── sql/
│   ├── 01_schema.sql           tables, keys and lookup values
│   └── 02_analysis.sql         the 13 questions
├── scripts/
│   ├── build_database.py       Excel → SQLite
│   └── make_charts.py          charts for this README
├── images/                     charts (SVG)
└── requirements.txt
```

## Data source

Dirección General de Tráfico (DGT), *Microdatos de accidentes con víctimas 2024* and its data dictionary, published at [dgt.es](https://www.dgt.es/menusecundario/dgt-en-cifras/dgt-en-cifras-resultados/dgt-en-cifras-detalle/Ficheros-de-microdatos-de-accidentes-con-victimas-2024/). The raw file and the generated database are not stored in this repository; the build script downloads the file.

## Author

Jaime Montero Anaya, Business Analytics student at Universidad Autónoma de Madrid. [LinkedIn](https://www.linkedin.com/in/jaime-montero-anaya-5b64b12a3)
