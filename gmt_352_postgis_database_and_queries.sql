-- GMT 352 Final Project - Onur Durmaz
-- PostGIS setup, sample data generation (200+ rows per table), and 5 queries

CREATE EXTENSION IF NOT EXISTS postgis;

-- Clean up old tables before recreating
DROP TABLE IF EXISTS citizen_report CASCADE;
DROP TABLE IF EXISTS air_quality_measurement CASCADE;
DROP TABLE IF EXISTS sensor_station CASCADE;
DROP TABLE IF EXISTS green_space CASCADE;
DROP TABLE IF EXISTS app_user CASCADE;
DROP TABLE IF EXISTS district CASCADE;

-- Table definitions (EPSG:4326 for all spatial columns)

CREATE TABLE district (
    district_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    population INTEGER NOT NULL CHECK (population > 0),
    area_km2 NUMERIC(10, 2) NOT NULL CHECK (area_km2 > 0),
    geom_polygon GEOMETRY(Polygon, 4326) NOT NULL
);

CREATE TABLE sensor_station (
    station_id SERIAL PRIMARY KEY,
    district_id INTEGER NOT NULL REFERENCES district(district_id) ON DELETE CASCADE,
    station_code VARCHAR(30) UNIQUE NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('Active', 'Maintenance', 'Faulty')),
    install_date DATE NOT NULL,
    geom_point GEOMETRY(Point, 4326) NOT NULL
);

CREATE TABLE air_quality_measurement (
    measurement_id SERIAL PRIMARY KEY,
    station_id INTEGER NOT NULL REFERENCES sensor_station(station_id) ON DELETE CASCADE,
    measured_at TIMESTAMP NOT NULL,
    pm25 NUMERIC(6, 2) NOT NULL CHECK (pm25 >= 0),
    pm10 NUMERIC(6, 2) NOT NULL CHECK (pm10 >= 0),
    no2 NUMERIC(6, 2) NOT NULL CHECK (no2 >= 0),
    aqi_score INTEGER NOT NULL CHECK (aqi_score >= 0 AND aqi_score <= 500)
);

CREATE TABLE green_space (
    green_space_id SERIAL PRIMARY KEY,
    district_id INTEGER NOT NULL REFERENCES district(district_id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    space_type VARCHAR(40) NOT NULL CHECK (space_type IN ('Urban Park', 'Forest', 'Recreation Area', 'Neighborhood Garden')),
    area_m2 NUMERIC(12, 2) NOT NULL CHECK (area_m2 > 0),
    geom_polygon GEOMETRY(Polygon, 4326) NOT NULL
);

CREATE TABLE app_user (
    user_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) UNIQUE NOT NULL,
    role VARCHAR(30) NOT NULL CHECK (role IN ('Citizen', 'Urban Planner', 'Field Technician', 'System Admin')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE citizen_report (
    report_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES app_user(user_id) ON DELETE CASCADE,
    district_id INTEGER NOT NULL REFERENCES district(district_id) ON DELETE CASCADE,
    green_space_id INTEGER REFERENCES green_space(green_space_id) ON DELETE SET NULL,
    category VARCHAR(50) NOT NULL CHECK (category IN ('High Air Pollution', 'Park Maintenance', 'Illegal Dumping', 'Tree Damage')),
    description TEXT NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('Pending', 'Reviewed', 'Resolved')),
    reported_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    geom_point GEOMETRY(Point, 4326) NOT NULL
);

-- GiST indexes for spatial queries
CREATE INDEX idx_district_geom ON district USING GIST (geom_polygon);
CREATE INDEX idx_station_geom ON sensor_station USING GIST (geom_point);
CREATE INDEX idx_greenspace_geom ON green_space USING GIST (geom_polygon);
CREATE INDEX idx_report_geom ON citizen_report USING GIST (geom_point);

-- Seed data (200+ rows per table, coordinates inside Ankara bounding box)

-- Districts (200 zones)
INSERT INTO district (name, population, area_km2, geom_polygon)
SELECT
    (ARRAY['Cankaya', 'Kecioren', 'Yenimahalle', 'Mamak', 'Etimesgut', 'Sincan', 'Altindag', 'Golbasi'])[1 + (g % 8)]
        || ' Zone-' || g,
    15000 + (g * 437) % 120000,
    ROUND((2.5 + ((g * 17) % 45) * 0.35)::numeric, 2),
    ST_SetSRID(
        ST_MakeEnvelope(
            32.65 + ((g % 20) * 0.015),
            39.80 + ((g / 20) * 0.020),
            32.665 + ((g % 20) * 0.015),
            39.820 + ((g / 20) * 0.020)
        ),
        4326
    )
FROM generate_series(1, 200) AS g;

-- Sensor stations (220 stations)
INSERT INTO sensor_station (district_id, station_code, status, install_date, geom_point)
SELECT
    1 + (g % 200),
    'ANK-AQ-' || LPAD(g::text, 4, '0'),
    CASE
        WHEN g % 15 = 0 THEN 'Faulty'
        WHEN g % 9 = 0 THEN 'Maintenance'
        ELSE 'Active'
    END,
    DATE '2021-01-01' + (g * 5),
    ST_SetSRID(
        ST_MakePoint(
            32.655 + ((g % 20) * 0.015) + ((g % 5) * 0.001),
            39.805 + (((g % 200) / 20) * 0.020) + ((g % 4) * 0.001)
        ),
        4326
    )
FROM generate_series(1, 220) AS g;

-- Air quality readings (600 rows)
INSERT INTO air_quality_measurement (station_id, measured_at, pm25, pm10, no2, aqi_score)
SELECT
    1 + (g % 220),
    TIMESTAMP '2026-12-01 00:00:00' + (g * INTERVAL '1 hour'),
    ROUND((8.0 + ((g * 13) % 65) + (g % 7) * 0.4)::numeric, 2),
    ROUND((15.0 + ((g * 19) % 110) + (g % 5) * 0.6)::numeric, 2),
    ROUND((10.0 + ((g * 11) % 85))::numeric, 2),
    LEAST(300, 25 + ((g * 17) % 185))
FROM generate_series(1, 600) AS g;

-- Green spaces (240 polygons)
INSERT INTO green_space (district_id, name, space_type, area_m2, geom_polygon)
SELECT
    1 + (g % 200),
    (ARRAY['Kugulu Park', 'Genclik Parki', 'Segmenler Parki', 'Botanik Park', 'Dikmen Vadisi', 'Goksu Parki', 'Mogan Parki', 'Harikalar Diyari'])[1 + (g % 8)]
        || ' Sector ' || g,
    (ARRAY['Urban Park', 'Forest', 'Recreation Area', 'Neighborhood Garden'])[1 + (g % 4)],
    ROUND((4500 + ((g * 1231) % 180000))::numeric, 2),
    ST_SetSRID(
        ST_MakeEnvelope(
            32.652 + ((g % 20) * 0.015),
            39.802 + (((g % 200) / 20) * 0.020),
            32.658 + ((g % 20) * 0.015),
            39.808 + (((g % 200) / 20) * 0.020)
        ),
        4326
    )
FROM generate_series(1, 240) AS g;

-- Users (220 accounts)
INSERT INTO app_user (full_name, email, role, created_at)
SELECT
    'User_' || g || ' Ankara',
    'user' || g || '@ankara-gis.org',
    CASE
        WHEN g <= 180 THEN 'Citizen'
        WHEN g <= 200 THEN 'Urban Planner'
        WHEN g <= 215 THEN 'Field Technician'
        ELSE 'System Admin'
    END,
    TIMESTAMP '2025-01-01 09:00:00' + (g * INTERVAL '1 day')
FROM generate_series(1, 220) AS g;

-- Citizen reports (250 rows)
INSERT INTO citizen_report (user_id, district_id, green_space_id, category, description, status, reported_at, geom_point)
SELECT
    1 + (g % 180),
    1 + (g % 200),
    CASE WHEN g % 3 = 0 THEN NULL ELSE 1 + (g % 240) END,
    (ARRAY['High Air Pollution', 'Park Maintenance', 'Illegal Dumping', 'Tree Damage'])[1 + (g % 4)],
    'Report #' || g || ' logged from map UI.',
    (ARRAY['Pending', 'Reviewed', 'Resolved'])[1 + (g % 3)],
    TIMESTAMP '2026-12-01 08:00:00' + (g * INTERVAL '2 hours'),
    ST_SetSRID(
        ST_MakePoint(
            32.654 + ((g % 20) * 0.015),
            39.804 + (((g % 200) / 20) * 0.020)
        ),
        4326
    )
FROM generate_series(1, 250) AS g;

-- Queries

-- Q1: Districts with average PM2.5 above 25 (active sensors only)
SELECT
    d.name AS district_name,
    COUNT(m.measurement_id) AS total_readings,
    ROUND(AVG(m.pm25), 2) AS avg_pm25,
    ROUND(AVG(m.pm10), 2) AS avg_pm10,
    ROUND(AVG(m.aqi_score), 1) AS avg_aqi
FROM district d
JOIN sensor_station s ON d.district_id = s.district_id
JOIN air_quality_measurement m ON s.station_id = m.station_id
WHERE s.status = 'Active'
GROUP BY d.district_id, d.name
HAVING AVG(m.pm25) > 25.0
ORDER BY avg_pm25 DESC
LIMIT 10;

-- Q2: Green space area per capita by district (lowest 10)
SELECT
    d.name AS district_name,
    d.population,
    COALESCE(ROUND(SUM(g.area_m2), 2), 0) AS total_green_m2,
    ROUND(COALESCE(SUM(g.area_m2), 0) / d.population, 2) AS green_m2_per_capita
FROM district d
LEFT JOIN green_space g ON d.district_id = g.district_id
GROUP BY d.district_id, d.name, d.population
ORDER BY green_m2_per_capita ASC
LIMIT 10;

-- Q3: Compare PM10 and PM2.5 for stations within 500m of a green space vs. further away
SELECT
    CASE
        WHEN EXISTS (
            SELECT 1 FROM green_space g
            WHERE ST_DWithin(s.geom_point::geography, g.geom_polygon::geography, 500)
        ) THEN 'Within 500m of Green Space'
        ELSE 'More than 500m from Green Space'
    END AS proximity_zone,
    COUNT(DISTINCT s.station_id) AS station_count,
    ROUND(AVG(m.pm10), 2) AS avg_pm10,
    ROUND(AVG(m.pm25), 2) AS avg_pm25
FROM sensor_station s
JOIN air_quality_measurement m ON s.station_id = m.station_id
WHERE s.status = 'Active'
GROUP BY proximity_zone;

-- Q4: Nearest green space to pending high air pollution reports (using KNN <->)
SELECT
    r.report_id,
    d.name AS district_name,
    nearest_gs.name AS nearest_green_space,
    ROUND(ST_Distance(r.geom_point::geography, nearest_gs.geom_polygon::geography)::numeric, 1) AS distance_meters
FROM citizen_report r
JOIN district d ON r.district_id = d.district_id
CROSS JOIN LATERAL (
    SELECT g.name, g.geom_polygon
    FROM green_space g
    ORDER BY r.geom_point <-> g.geom_polygon
    LIMIT 1
) AS nearest_gs
WHERE r.status = 'Pending' AND r.category = 'High Air Pollution'
ORDER BY distance_meters DESC
LIMIT 10;

-- Q5: Faulty or maintenance stations in most populated districts
SELECT
    s.station_code,
    s.status,
    d.name AS district_name,
    d.population,
    COUNT(r.report_id) AS pending_citizen_reports
FROM sensor_station s
JOIN district d ON s.district_id = d.district_id
LEFT JOIN citizen_report r ON d.district_id = r.district_id AND r.status = 'Pending'
WHERE s.status IN ('Faulty', 'Maintenance')
GROUP BY s.station_id, s.station_code, s.status, d.name, d.population
ORDER BY d.population DESC, pending_citizen_reports DESC
LIMIT 10;