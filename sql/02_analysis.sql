-- =============================================================================
-- Road accidents with victims in Spain, 2024 (DGT microdata)
-- 02_analysis.sql: 13 business questions, from basic to advanced SQL
-- Focus: Madrid city (municipality_code = 28079) compared with Spain
-- Dialect: SQLite 3.25+ (window functions)
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 1. Size of the problem
-- -----------------------------------------------------------------------------

-- Q1. How many accidents with victims were there in Spain in 2024?
SELECT COUNT(*) AS accidents
FROM accidents;

-- Q2. How many happened in the Madrid region (province) and in Madrid city?
SELECT
    SUM(CASE WHEN province_code = 28 THEN 1 ELSE 0 END)         AS madrid_province,
    SUM(CASE WHEN municipality_code = 28079 THEN 1 ELSE 0 END)  AS madrid_city,
    ROUND(100.0 * SUM(CASE WHEN municipality_code = 28079 THEN 1 ELSE 0 END) / COUNT(*), 1)
                                                                AS city_pct_of_spain
FROM accidents;

-- Q3. Victims in Madrid city by severity
SELECT
    SUM(killed)            AS killed,
    SUM(seriously_injured) AS seriously_injured,
    SUM(slightly_injured)  AS slightly_injured,
    SUM(victims)           AS total_victims
FROM accidents
WHERE municipality_code = 28079;


-- -----------------------------------------------------------------------------
-- 2. When do accidents happen?
-- -----------------------------------------------------------------------------

-- Q4. Accidents per month in Madrid city
SELECT month, COUNT(*) AS accidents
FROM accidents
WHERE municipality_code = 28079
GROUP BY month
ORDER BY month;

-- Q5. The five hours of the day with the most accidents in Madrid city
SELECT hour, COUNT(*) AS accidents
FROM accidents
WHERE municipality_code = 28079
GROUP BY hour
ORDER BY accidents DESC
LIMIT 5;

-- Q6. Accidents per day of the week in Madrid city (with day names)
SELECT w.day, COUNT(*) AS accidents
FROM accidents AS a
JOIN weekdays  AS w ON a.weekday = w.weekday
WHERE a.municipality_code = 28079
GROUP BY a.weekday, w.day
ORDER BY a.weekday;


-- -----------------------------------------------------------------------------
-- 3. Where and how?
-- -----------------------------------------------------------------------------

-- Q7. Provinces with more than 3,000 accidents
SELECT p.province, COUNT(*) AS accidents
FROM accidents AS a
JOIN provinces AS p ON a.province_code = p.province_code
GROUP BY p.province
HAVING COUNT(*) > 3000
ORDER BY accidents DESC;

-- Q8. The five most common accident types in Madrid city and their share
SELECT
    t.description AS accident_type,
    COUNT(*)      AS accidents,
    ROUND(100.0 * COUNT(*) /
          (SELECT COUNT(*) FROM accidents WHERE municipality_code = 28079), 1) AS pct
FROM accidents      AS a
JOIN accident_types AS t ON a.accident_type = t.accident_type
WHERE a.municipality_code = 28079
GROUP BY t.description
ORDER BY accidents DESC
LIMIT 5;


-- -----------------------------------------------------------------------------
-- 4. Which accidents are most severe?
--    "Serious victims" = killed + seriously injured (the KSI indicator)
-- -----------------------------------------------------------------------------

-- Q9. Serious victims per 1,000 accidents by accident type (types with >= 100 accidents)
SELECT
    t.description                                   AS accident_type,
    COUNT(*)                                        AS accidents,
    SUM(a.killed + a.seriously_injured)             AS serious_victims,
    ROUND(1000.0 * SUM(a.killed + a.seriously_injured) / COUNT(*), 1) AS serious_per_1000
FROM accidents      AS a
JOIN accident_types AS t ON a.accident_type = t.accident_type
WHERE a.municipality_code = 28079
GROUP BY t.description
HAVING COUNT(*) >= 100
ORDER BY serious_per_1000 DESC;

-- Q10. Are night-time accidents more severe? Share of accidents with a serious victim by time band
SELECT
    CASE
        WHEN hour BETWEEN 0  AND 6  THEN '1. Early morning (0-6h)'
        WHEN hour BETWEEN 7  AND 14 THEN '2. Morning (7-14h)'
        WHEN hour BETWEEN 15 AND 20 THEN '3. Afternoon (15-20h)'
        ELSE                             '4. Night (21-23h)'
    END                                                                       AS time_band,
    COUNT(*)                                                                  AS accidents,
    ROUND(100.0 * AVG(CASE WHEN killed + seriously_injured > 0 THEN 1 ELSE 0 END), 1) AS pct_serious
FROM accidents
WHERE municipality_code = 28079
GROUP BY time_band
ORDER BY time_band;

-- Q11. Does the weather matter? Madrid region, by weather condition
SELECT
    m.description                                                             AS weather,
    COUNT(*)                                                                  AS accidents,
    ROUND(100.0 * AVG(CASE WHEN a.killed + a.seriously_injured > 0 THEN 1 ELSE 0 END), 1) AS pct_serious
FROM accidents          AS a
JOIN weather_conditions AS m ON a.weather = m.weather
WHERE a.province_code = 28
GROUP BY m.description
ORDER BY accidents DESC;


-- -----------------------------------------------------------------------------
-- 5. Benchmarking
-- -----------------------------------------------------------------------------

-- Q12. Madrid vs Valladolid (cities): volume and accident profile
SELECT
    CASE municipality_code WHEN 28079 THEN 'Madrid' WHEN 47186 THEN 'Valladolid' END AS city,
    COUNT(*)                                          AS accidents,
    ROUND(1.0 * SUM(victims) / COUNT(*), 2)           AS victims_per_accident,
    ROUND(100.0 * AVG(accident_type = 7), 1)          AS pct_pedestrian_hit,
    ROUND(100.0 * AVG(at_intersection), 1)            AS pct_at_intersection
FROM accidents
WHERE municipality_code IN (28079, 47186)
GROUP BY city;

-- Q13. Deadliest provinces: deaths per 1,000 accidents, ranked with a window function,
--      plus each province's share of all deaths in Spain (provinces with >= 1,000 accidents)
WITH by_province AS (
    SELECT
        p.province,
        COUNT(*)                     AS accidents,
        SUM(a.killed)                AS killed,
        SUM(SUM(a.killed)) OVER ()   AS spain_killed      -- computed before the filter below
    FROM accidents AS a
    JOIN provinces AS p ON a.province_code = p.province_code
    GROUP BY p.province
)
SELECT
    RANK() OVER (ORDER BY 1.0 * killed / accidents DESC)       AS rank,
    province,
    accidents,
    killed,
    ROUND(1000.0 * killed / accidents, 1)                      AS killed_per_1000,
    ROUND(100.0 * killed / spain_killed, 1)                    AS pct_of_spain_deaths
FROM by_province
WHERE accidents >= 1000
ORDER BY rank
LIMIT 10;
