-- =============================================================================
-- Road accidents with victims in Spain, 2024 (DGT microdata)
-- 01_schema.sql: tables and lookup values
-- Codes and labels follow the official DGT data dictionary (translated to English).
-- =============================================================================

DROP TABLE IF EXISTS accidents;
DROP TABLE IF EXISTS provinces;
DROP TABLE IF EXISTS weekdays;
DROP TABLE IF EXISTS accident_types;
DROP TABLE IF EXISTS road_types;
DROP TABLE IF EXISTS weather_conditions;
DROP TABLE IF EXISTS lighting_conditions;

CREATE TABLE provinces (
    province_code INTEGER PRIMARY KEY,
    province      TEXT NOT NULL
);

CREATE TABLE weekdays (
    weekday INTEGER PRIMARY KEY,   -- 1 = Monday ... 7 = Sunday
    day     TEXT NOT NULL
);

CREATE TABLE accident_types (
    accident_type INTEGER PRIMARY KEY,
    description   TEXT NOT NULL
);

CREATE TABLE road_types (
    road_type   INTEGER PRIMARY KEY,
    description TEXT NOT NULL
);

CREATE TABLE weather_conditions (
    weather     INTEGER PRIMARY KEY,
    description TEXT NOT NULL
);

CREATE TABLE lighting_conditions (
    lighting    INTEGER PRIMARY KEY,
    description TEXT NOT NULL
);

CREATE TABLE accidents (
    accident_id          INTEGER PRIMARY KEY,
    month                INTEGER NOT NULL,             -- 1-12
    weekday              INTEGER REFERENCES weekdays,
    hour                 INTEGER,                      -- 0-23
    province_code        INTEGER REFERENCES provinces,
    municipality_code    INTEGER,                      -- INE code (28079 = Madrid city, 0 = town under 5,000 inhabitants)
    is_urban             INTEGER,                      -- 1 = urban road, 0 = interurban road
    road_type            INTEGER REFERENCES road_types,
    accident_type        INTEGER REFERENCES accident_types,
    at_intersection      INTEGER,                      -- 1 = yes, 0 = no
    weather              INTEGER REFERENCES weather_conditions,
    lighting             INTEGER REFERENCES lighting_conditions,
    killed               INTEGER,                      -- all victim counts use the official 30-day criterion
    seriously_injured    INTEGER,                      -- hospitalised more than 24 hours
    slightly_injured     INTEGER,
    victims              INTEGER,                      -- killed + seriously_injured + slightly_injured
    vehicles             INTEGER,
    pedestrians_killed   INTEGER,
    cyclists_killed      INTEGER,
    motorcyclists_killed INTEGER,
    e_scooter_killed     INTEGER                       -- personal mobility vehicles (VMP)
);

CREATE INDEX idx_accidents_municipality ON accidents (municipality_code);
CREATE INDEX idx_accidents_province     ON accidents (province_code);

INSERT INTO provinces VALUES
 (1,'Araba/Álava'),(2,'Albacete'),(3,'Alicante/Alacant'),(4,'Almería'),(5,'Ávila'),(6,'Badajoz'),
 (7,'Balears, Illes'),(8,'Barcelona'),(9,'Burgos'),(10,'Cáceres'),(11,'Cádiz'),(12,'Castellón/Castelló'),
 (13,'Ciudad Real'),(14,'Córdoba'),(15,'Coruña, A'),(16,'Cuenca'),(17,'Girona'),(18,'Granada'),
 (19,'Guadalajara'),(20,'Gipuzkoa'),(21,'Huelva'),(22,'Huesca'),(23,'Jaén'),(24,'León'),(25,'Lleida'),
 (26,'Rioja, La'),(27,'Lugo'),(28,'Madrid'),(29,'Málaga'),(30,'Murcia'),(31,'Navarra'),(32,'Ourense'),
 (33,'Asturias'),(34,'Palencia'),(35,'Palmas, Las'),(36,'Pontevedra'),(37,'Salamanca'),
 (38,'Santa Cruz de Tenerife'),(39,'Cantabria'),(40,'Segovia'),(41,'Sevilla'),(42,'Soria'),
 (43,'Tarragona'),(44,'Teruel'),(45,'Toledo'),(46,'Valencia/València'),(47,'Valladolid'),(48,'Bizkaia'),
 (49,'Zamora'),(50,'Zaragoza'),(51,'Ceuta'),(52,'Melilla');

INSERT INTO weekdays VALUES
 (1,'Monday'),(2,'Tuesday'),(3,'Wednesday'),(4,'Thursday'),(5,'Friday'),(6,'Saturday'),(7,'Sunday');

INSERT INTO accident_types VALUES
 (1,'Head-on collision'),(2,'Head-on/side collision'),(3,'Side collision'),(4,'Rear-end collision'),
 (5,'Multiple or chain collision'),(6,'Collision with obstacle or road element'),(7,'Pedestrian hit'),
 (8,'Animal hit'),(9,'Rollover'),(10,'Fall (two-wheelers)'),(11,'Run-off-road only'),
 (12,'Run-off-road left, with collision'),(13,'Run-off-road left, over embankment'),
 (14,'Run-off-road left, with rollover'),(15,'Run-off-road left, other'),
 (16,'Run-off-road right, with collision'),(17,'Run-off-road right, over embankment'),
 (18,'Run-off-road right, with rollover'),(19,'Run-off-road right, other'),(20,'Other');

INSERT INTO road_types VALUES
 (1,'Toll motorway'),(2,'Free motorway'),(3,'Dual carriageway (autovía)'),(4,'Expressway'),
 (5,'Conventional road, dual carriageway'),(6,'Conventional road, single carriageway'),(7,'Service road'),
 (8,'Slip road'),(9,'Street'),(10,'Local road'),(11,'Enclosed area'),(12,'Cycle lane'),(13,'Cycle path'),
 (14,'Other');

INSERT INTO weather_conditions VALUES
 (1,'Clear'),(2,'Cloudy'),(3,'Light rain'),(4,'Heavy rain'),(5,'Hail'),(6,'Snow'),(7,'Unknown'),
 (999,'Not specified');

INSERT INTO lighting_conditions VALUES
 (1,'Daylight'),(2,'Dawn/dusk, no street lighting'),(3,'Dawn/dusk, street lighting'),
 (4,'Night, street lighting on'),(5,'Night, street lighting off'),(6,'Night, no street lighting'),
 (999,'Not specified');
