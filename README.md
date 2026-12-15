# GMT352-Final-Project
# Smart Urban Air Quality & Green Space Monitoring System

**Course:** GMT 352 – Geographical Information Systems (Final Project)  
**Department:** Department of Geomatics Engineering, Hacettepe University  
**Instructor:** Dr. Berk Anbaroğlu  
**Author:** Onur Durmaz  

---

## 1. Problem Definition & UN SDG Alignment (Week 1)

### Problem Definition
Rapid urbanization and increasing traffic density in metropolitan areas such as Ankara put significant pressure on urban air quality while reducing equitable access to public green spaces. Although environmental monitoring stations collect air pollution metrics and municipalities maintain park inventories, these datasets are often stored in isolated silos without spatial integration or citizen feedback.

In this project, I aim to design and develop a geospatial database and monitoring system that integrates urban air quality sensor measurements, green space polygons, administrative district boundaries, and crowdsourced citizen reports. The system enables spatial analysis of the relationship between air pollution levels and urban green infrastructure, supporting data-driven decision-making for healthier cities.

### Linkage with UN Sustainable Development Goals (UN SDGs)
This project directly aligns with **UN SDG 11: Sustainable Cities and Communities**:

* **Target 11.6:** *Reduce the adverse per capita environmental impact of cities, including by paying special attention to air quality and municipal waste management.*
  * **Indicator 11.6.2 (Annual mean levels of fine particulate matter, e.g., PM2.5 and PM10, in cities):** My system continuously stores time-series sensor observations (`PM2.5`, `PM10`, `NO2`, `AQI`) linked to specific districts, allowing planners to calculate population-weighted pollution averages and detect hotspot areas exceeding WHO/national thresholds.
* **Target 11.7:** *Provide universal access to safe, inclusive, and accessible green and public spaces.*
  * **Indicator 11.7.1 (Average share of the built-up area of cities that is open space for public use):** By storing park and green space geometries alongside district polygons and population attributes, the system computes green space per capita and identifies underserved neighborhoods.

### Legal and Ethical Considerations
* **Data Privacy & Personal Data Protection (KVKK / GDPR):** Citizens submit location-based environmental reports through the platform. To protect user privacy, personal identifiers are separated from public map layers, exact residential locations are not exposed publicly, and user credentials are stored securely.
* **Data Licensing & Attribution:** Real-world datasets used in the system—such as OpenStreetMap (ODbL license) for green space geometries and official air quality monitoring networks (e.g., Ministry of Environment / OpenAQ)—are properly attributed and used in compliance with open-data terms.
* **Transparency & Bias Mitigation:** Low-cost or sparse air quality sensors can produce measurement uncertainty. The system tracks sensor operational status (`Active`, `Maintenance`, `Faulty`) so that uncalibrated or outdated readings are excluded from official reports, preventing misleading conclusions.

---

## 2. Mini-World, Stakeholders & Requirements (Week 2)

### Mini-World Description
The mini-world represents an urban environmental monitoring domain focused on central districts of Ankara. It consists of administrative **districts** (polygons) containing **air quality sensor stations** (points) and **green spaces** such as parks and recreational areas (polygons). Each sensor station periodically records **air quality measurements** (`PM2.5`, `PM10`, `NO2`, and `AQI`). Registered **users** interact with the system according to their roles; in particular, citizens can submit geocoded **citizen reports** regarding local air pollution events or green space maintenance issues, which are spatially linked to districts and optionally to specific green spaces.

### Stakeholders (Actors) and System Services

| Stakeholder / Actor | How the System Serves Them |
| :--- | :--- |
| **Citizen** | Views real-time air quality levels in their district, locates the nearest accessible green spaces, and submits geotagged environmental/pollution reports. |
| **Urban Planner / Municipality** | Runs spatial queries to identify districts with high pollution and low green space per capita, tracks SDG 11 indicators, and prioritizes new park or afforestation investments. |
| **Field Technician** | Monitors sensor station health, receives alerts about faulty sensors, logs maintenance activities, and updates station operational statuses. |
| **System Administrator** | Manages user roles and permissions, maintains PostGIS database integrity, and oversees external dataset synchronization. |

### System Requirements

#### Functional Requirements
1. The system shall store spatial geometries for districts (`Polygon`), green spaces (`Polygon`), sensor stations (`Point`), and citizen reports (`Point`).
2. The system shall record timestamped air quality measurements (`PM2.5`, `PM10`, `NO2`, `AQI`) for each active sensor station.
3. Citizens shall be able to submit location-based environmental reports and track their resolution status (`Pending`, `Reviewed`, `Resolved`).
4. Urban planners shall be able to execute spatial queries (e.g., buffer analysis, point-in-polygon aggregation, nearest-neighbor search) to evaluate air quality relative to green space availability.
5. Field technicians shall be able to update sensor station statuses and record maintenance logs.

#### Non-Functional Requirements
1. **Spatial Reference Consistency:** All geospatial layers shall use a standardized Coordinate Reference System (WGS84 / `EPSG:4326` for storage and appropriate projected CRS for distance/area calculations).
2. **Scalability & Performance:** The database schema shall support spatial indexing (GiST) and efficiently handle at least 200+ records per table as well as growing time-series sensor data.
3. **Security & Access Control:** Role-Based Access Control (RBAC) shall ensure that only authorized actors can modify sensor statuses, resolve reports, or manage system data.

---

## 3. System Design Diagrams (Week 2)

### 3.1. Entity-Relationship (ER) Diagram
The database design includes **6 core entities**: `DISTRICT`, `SENSOR_STATION`, `AIR_QUALITY_MEASUREMENT`, `GREEN_SPACE`, `USER`, and `CITIZEN_REPORT`.

```mermaid
erDiagram
    DISTRICT ||--o{ SENSOR_STATION : contains
    DISTRICT ||--o{ GREEN_SPACE : contains
    SENSOR_STATION ||--o{ AIR_QUALITY_MEASUREMENT : records
    USER ||--o{ CITIZEN_REPORT : submits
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

    USER {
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

---

### 3.2. Class Diagram
The class diagram models the static structure of the system, illustrating **Inheritance (`IS-A`)**, **Aggregation (`HAS-A`)**, and **Association** relationships among classes.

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

---

### 3.3. Use-Case Diagram
The use-case diagram captures the core functional requirements and interactions between actors and the system, including `<<include>>` and `<<extend>>` relationships.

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

---

### 3.4. Sequence Diagram
The sequence diagram demonstrates the time-ordered interaction between system components when a **Citizen** submits a location-based environmental report.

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

## 4. Next Steps (Week 3)
* Implement the relational & spatial schema in **PostgreSQL / PostGIS**.
* Integrate real-world datasets (e.g., Ankara district boundaries and OpenStreetMap green space polygons).
* Populate each table with at least **200 artificial/real records**.
* Write and document at least **5 spatial SQL queries** demonstrating the system's analytical capabilities.
