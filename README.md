# Smart Urban Air Quality & Green Space Monitoring System

**Course:** GMT 352 – Geographical Information Systems (Final Project)  
**Department:** Department of Geomatics Engineering, Hacettepe University  
**Instructor:** Dr. Berk Anbaroğlu  
**Author:** Onur Durmaz (2210674030)  

---

## 1. Problem Definition & UN SDG Alignment

### Problem Definition
Rapid urbanization and increasing traffic density in metropolitan areas like Ankara put pressure on urban air quality while reducing equitable access to public green spaces. Although environmental monitoring stations collect air pollution metrics and municipalities maintain park inventories, these datasets are usually kept in separate systems without spatial integration or citizen feedback.

In this project, I designed and implemented a PostgreSQL/PostGIS geospatial database and monitoring framework that integrates urban air quality sensor measurements, green space polygons, administrative district boundaries, and crowdsourced citizen reports. The system enables spatial analysis of the relationship between air pollution levels and urban green infrastructure to support data-driven urban planning.

### Linkage with UN Sustainable Development Goals (UN SDGs)
This project aligns with **UN SDG 11: Sustainable Cities and Communities**:

* **Target 11.6 (Indicator 11.6.2 – Annual mean levels of fine particulate matter):** The database stores time-series observations (`PM2.5`, `PM10`, `NO2`, `AQI`) linked to specific districts, allowing planners to monitor compliance with WHO guidelines and detect pollution hotspots.
* **Target 11.7 (Indicator 11.7.1 – Share of built-up area that is open space for public use):** By combining green space polygons with district boundaries and population data, the system calculates green space per capita (`m²/person`) and identifies underserved areas.

### Literature Basis (Scopus)
The spatial analysis logic in this project builds on **Moradpour & Hosseini (2020)**, who investigated the impact of urban green spaces on particulate matter dispersion and showed measurable PM10/PM2.5 reductions near vegetated zones. Based on these findings, the database schema explicitly links `sensor_station` points and `green_space` polygons to allow proximity-based (`500m` buffer) air quality comparisons.

### Legal and Ethical Considerations
* **Data Privacy (KVKK / GDPR):** Citizen reports are linked to user accounts in the backend, but personal identifiers are separated from public map layers to avoid exposing residential locations.
* **Data Licensing & Attribution:** Real-world reference data (Ankara administrative districts, OpenStreetMap parks under ODbL, and public air quality station locations) are properly attributed.
* **Sensor Reliability:** Each station tracks its operational status (`Active`, `Maintenance`, `Faulty`) so uncalibrated or faulty readings are excluded from official averages.

---

## 2. Mini-World, Stakeholders & Requirements

### Mini-World Description
The mini-world models an urban environmental monitoring system for Ankara. It includes administrative **districts and urban sub-zones** (`Polygon`), **air quality sensor stations** (`Point`), periodic **air quality measurements**, **green spaces** such as parks and urban forests (`Polygon`), registered **users**, and geotagged **citizen reports** (`Point`) regarding local pollution or park maintenance issues.

### Stakeholders (Actors)

| Stakeholder / Actor | How the System Serves Them |
| :--- | :--- |
| **Citizen** | Checks local air quality, finds the nearest accessible green spaces, and submits geotagged environmental reports. |
| **Urban Planner / Municipality** | Runs spatial queries to detect high-pollution and low-green-space districts and tracks SDG 11 indicators. |
| **Field Technician** | Monitors station statuses, prioritizes faulty/maintenance sensors based on nearby citizen reports, and logs updates. |
| **System Administrator** | Manages user roles, maintains PostGIS database integrity, and oversees dataset updates. |

### Key Requirements
* **Functional:** Store spatial geometries (`EPSG:4326`), record timestamped pollutant measurements, manage citizen reports (`Pending`, `Reviewed`, `Resolved`), and support spatial queries (buffer, KNN, aggregation).
* **Non-Functional:** Consistent coordinate reference system (`EPSG:4326` with geography casting for metric distance calculations), GiST spatial indexing for query performance, and role-based access control.

---

## 3. System Design Diagrams

### 3.1. Entity-Relationship (ER) Diagram
The schema consists of **6 core entities**: `district`, `green_space`, `sensor_station`, `air_quality_measurement`, `app_user`, and `citizen_report`.

```mermaid
erDiagram
    DISTRICT ||--o{ SENSOR_STATION : contains
    DISTRICT ||--o{ GREEN_SPACE : contains
    SENSOR_STATION ||--o{ AIR_QUALITY_MEASUREMENT : records
    APP_USER ||--o{ CITIZEN_REPORT : submits
    DISTRICT ||--o{ CITIZEN_REPORT : located_in
    GREEN_SPACE ||--o{ CITIZEN_REPORT : references

    DISTRICT {
        int district_id PK
        string name
        int population
        float area_km2
        geometry geom_polygon
    }

    SENSOR_STATION {
        int station_id PK
        int district_id FK
        string station_code
        string status
        date install_date
        geometry geom_point
    }

    AIR_QUALITY_MEASUREMENT {
        int measurement_id PK
        int station_id FK
        datetime measured_at
        float pm25
        float pm10
        float no2
        int aqi_score
    }

    GREEN_SPACE {
        int green_space_id PK
        int district_id FK
        string name
        string space_type
        float area_m2
        geometry geom_polygon
    }

    APP_USER {
        int user_id PK
        string full_name
        string email
        string role
        datetime created_at
    }

    CITIZEN_REPORT {
        int report_id PK
        int user_id FK
        int district_id FK
        int green_space_id FK
        string category
        string description
        string status
        datetime reported_at
        geometry geom_point
    }
```

### 3.2. Class Diagram

```mermaid
classDiagram
    class User {
        -int userId
        -String fullName
        -String email
        +login()
        +viewMap()
    }

    class Citizen {
        -int reportCount
        +submitReport()
        +checkAirQuality()
    }

    class UrbanPlanner {
        -String department
        +runSpatialAnalysis()
        +generateSDGReport()
    }

    class FieldTechnician {
        -String certificationId
        +updateStationStatus()
        +logMaintenance()
    }

    class District {
        -int districtId
        -String name
        -Geometry boundary
        +calcGreenSpaceRatio()
        +getAverageAQI()
    }

    class SensorStation {
        -int stationId
        -String status
        -Geometry location
        +recordMeasurement()
        +checkHealth()
    }

    class AirQualityMeasurement {
        -int measurementId
        -DateTime measuredAt
        -float pm25
        -float pm10
        +calculateAQI()
    }

    class CitizenReport {
        -int reportId
        -String category
        -String status
        -Geometry location
        +updateStatus()
    }

    User <|-- Citizen : IS-A
    User <|-- UrbanPlanner : IS-A
    User <|-- FieldTechnician : IS-A

    District "1" o-- "0..*" SensorStation : HAS-A
    SensorStation "1" -- "0..*" AirQualityMeasurement : records
    Citizen "1" -- "0..*" CitizenReport : submits
    FieldTechnician "1" -- "0..*" SensorStation : maintains
```

### 3.3. Use-Case Diagram

```mermaid
flowchart LR
    Citizen([Citizen])
    Planner([Urban Planner])
    Tech([Field Technician])

    subgraph System [Smart Urban Air Quality & Green Space Monitoring System]
        UC1((View Air Quality Map))
        UC2((Find Nearest Green Space))
        UC3((Submit Environmental Report))
        UC4((Validate Location))
        UC5((Attach Photo Evidence))
        UC6((Run Spatial Analysis))
        UC7((Generate UN SDG 11 Report))
        UC8((Update Sensor Status))
    end

    Citizen --> UC1
    Citizen --> UC2
    Citizen --> UC3
    UC3 -.->|"<<include>>"| UC4
    UC5 -.->|"<<extend>>"| UC3

    Planner --> UC1
    Planner --> UC6
    Planner --> UC7
    UC7 -.->|"<<include>>"| UC6

    Tech --> UC8
```

### 3.4. Sequence Diagram

```mermaid
sequenceDiagram
    actor Citizen as :Citizen
    participant UI as :WebMapUI
    participant API as :ReportController
    participant GIS as :SpatialValidator
    participant DB as :PostGISDatabase

    Citizen->>UI: 1: submitReport(category, desc, lat, lon)
    activate UI
    UI->>API: 1.1: postReportData()
    activate API
    API->>GIS: 1.2: validateLocationInDistrict(lat, lon)
    activate GIS
    GIS-->>API: 1.2.1: districtId / validationResult
    deactivate GIS

    alt location is within study area
        API->>DB: 1.3: insertCitizenReport(data, districtId)
        activate DB
        DB-->>API: 1.3.1: reportId (Success)
        deactivate DB
        API-->>UI: 1.4: returnSuccess(reportId)
        UI-->>Citizen: 1.5: displayConfirmation()
    else location out of bounds
        API-->>UI: 1.6: returnError("Location outside study area")
        UI-->>Citizen: 1.7: displayErrorMessage()
    end
    deactivate API
    deactivate UI
```

---

## 4. Database Realization & Spatial Queries (Week 3)

### Real-Life Dataset Integration & Record Counts
The database combines real-world Ankara reference data (25 administrative districts, 30 major neighborhoods, 20 major OpenStreetMap parks such as Gençlik Parkı, Seğmenler Parkı, Dikmen Vadisi, and Atatürk Orman Çiftliği, and 10 real monitoring station locations) with synthetic records to meet the project's minimum requirement of 200 rows per table:

| Table Name | Geometry Type | Record Count |
| :--- | :--- | :---: |
| `district` | `Polygon (EPSG:4326)` | 200 |
| `green_space` | `Polygon (EPSG:4326)` | 240 |
| `sensor_station` | `Point (EPSG:4326)` | 200 |
| `air_quality_measurement` | Non-spatial (Time-Series) | 600 |
| `app_user` | Non-spatial | 220 |
| `citizen_report` | `Point (EPSG:4326)` | 240 |

### Implemented Spatial & Analytical Queries
Six PostGIS queries are included in `database_setup_and_queries.sql`:
1. **Q1 (SDG 11.6.2):** Identifies the top 10 pollution hotspot districts exceeding WHO PM2.5 guidelines (`15 µg/m³`).
2. **Q2 (SDG 11.7.1):** Computes green space per capita (`m²/person`) across central Ankara districts to highlight underserved areas.
3. **Q3 (Green Space Mitigation):** Uses `ST_DWithin` (`500m` geography buffer) to compare mean PM2.5, PM10, and NO2 levels near green spaces versus built-up areas.
4. **Q4 (KNN Search):** Uses the PostGIS `<->` operator and `ST_Distance` to find the 5 nearest green spaces to Kızılay Square.
5. **Q5 (Maintenance Prioritization):** Ranks `Faulty` and `Maintenance` stations by the number of pending citizen reports within `1 km`.
6. **Q6 (Governance Analytics):** Summarizes citizen environmental reports and resolution rates by category.

---

## 5. Repository Structure & How to Run

```text
.
├── README.md                          # Project documentation and UML/ER diagrams
├── database_setup_and_queries.sql     # PostGIS schema, 1,700+ seed records, and 6 spatial queries
└── GMT352_Final_Report_Onur_Durmaz.pdf # Final project report (10 pages)
```

### Running the Database Script
1. Create a new database in PostgreSQL (e.g., `gmt352_ankara_gis`) with the PostGIS extension enabled.
2. Open **pgAdmin 4** (or `psql`) and execute `database_setup_and_queries.sql`.
3. The script will create all 6 tables, build GiST spatial indexes, insert 200+ records per table, and run the 6 analytical/spatial queries.
