# ParkFlow Parking Service

Microservicio independiente encargado de la operación central del parqueadero en **ParkFlow**: configuración inicial del parqueadero, pisos (incluyendo sótanos), zonas, espacios, mantenimientos, reservas y sesiones de parqueo (entradas, salidas, anulaciones y traslados).

---

## Stack tecnológico

- **Java 21**
- **Spring Boot 3.5.14** (`Web`, `OAuth2 Resource Server`, `Data JPA`, `Validation`, `Actuator`)
- **PostgreSQL** (`db_parking`) + **Flyway** (`flyway-core`, `flyway-database-postgresql`)
- **Maven** con Maven Wrapper (`./mvnw` / `mvnw.cmd`)
- **Docker** y **Docker Compose** para ejecución autónoma

---

## Estructura del repositorio

```text
parkflow-parking-service/
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── pom.xml
├── infra/
│   └── init-db.sql
└── src/
    ├── main/
    │   ├── java/com/parkflow/
    │   │   ├── ParkflowApplication.java
    │   │   ├── abandono/
    │   │   ├── configuracion/
    │   │   ├── controller/
    │   │   ├── espacios/
    │   │   ├── pisos/
    │   │   ├── reservas/
    │   │   ├── security/
    │   │   ├── sesiones/
    │   │   ├── shared/
    │   │   └── zonas/
    │   └── resources/
    │       ├── application.properties
    │       ├── application-dev.properties
    │       ├── application-docker.yml
    │       ├── application-migrate.properties
    │       └── db/migration/
    │           ├── V1__parking_schema.sql
    │           ├── V2__parking_invariants.sql
    │           ├── V3__parking_permissions.sql
    │           ├── V4__parking_entry_idempotency.sql
    │           ├── V5__pisos_admite_sotanos.sql
    │           └── V6__parking_reservas.sql
    └── test/
```

---

## Migraciones y base de datos

Las migraciones Flyway se encuentran autocontenidas en `src/main/resources/db/migration/`:

- `V1__parking_schema.sql`: esquema base de pisos, zonas, espacios, sesiones, mantenimientos, traslados, salidas excepcionales y casos de abandono.
- `V2__parking_invariants.sql`: restricciones e invariantes de integridad en PostgreSQL.
- `V3__parking_permissions.sql`: permisos del usuario de aplicación `parking_app`.
- `V4__parking_entry_idempotency.sql`: soporte de idempotencia para registro de entradas.
- `V5__pisos_admite_sotanos.sql`: soporte para niveles subterráneos/sótanos en pisos.
- `V6__parking_reservas.sql`: tablas y reglas para reservas y check-in.

---

## Endpoints principales y control de acceso

La autenticación es stateless mediante **JWT RS256** validado contra `IDENTITY_JWKS_URI`.

### Públicos (`permitAll`)

| Método | Ruta | Descripción |
| --- | --- | --- |
| `GET` | `/api/v1/health` | Health check funcional del módulo de parqueadero |
| `GET` | `/actuator/health` | Estado de salud de Actuator |
| `GET` | `/actuator/health/**` | Probes detallados de Actuator |

### Configuración y catálogos físicos

| Método | Ruta | Roles permitidos | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/parqueadero/configuracion` | `ADMINISTRADOR` | Configuración inicial del parqueadero |
| `GET` | `/api/v1/pisos`, `/api/v1/pisos/{id}` | `ADMINISTRADOR`, `OPERADOR` | Consulta de pisos |
| `POST` / `PUT` / `PATCH` | `/api/v1/pisos`, `/api/v1/pisos/{id}`, `/api/v1/pisos/{id}/habilitado` | `ADMINISTRADOR` | Creación, edición y habilitación de pisos |
| `GET` | `/api/zonas` | `ADMINISTRADOR`, `OPERADOR` | Listado de zonas |
| `POST` / `PUT` / `PATCH` | `/api/zonas`, `/api/zonas/{id}`, `/api/zonas/{id}/habilitada` | `ADMINISTRADOR` | Gestión de zonas |
| `GET` | `/api/v1/espacios`, `/api/v1/espacios/{id}` | `ADMINISTRADOR`, `OPERADOR` | Consulta de espacios |
| `POST` / `PUT` / `PATCH` | `/api/v1/espacios`, `/api/v1/espacios/{id}`, `/api/v1/espacios/{id}/habilitado` | `ADMINISTRADOR` | Gestión de espacios |
| `GET` | `/api/v1/espacios/{espacioId}/mantenimientos` | `ADMINISTRADOR`, `OPERADOR` | Historial/estado de mantenimientos |
| `POST` | `/api/v1/espacios/{espacioId}/mantenimientos` (`/finalizar`, `/cancelar`) | `ADMINISTRADOR` | Registro, cierre y cancelación de mantenimientos |

### Reservas y sesiones de parqueo

| Método | Ruta | Roles permitidos | Descripción |
| --- | --- | --- | --- |
| `POST` / `GET` / `PATCH` | `/api/v1/reservas`, `/api/v1/reservas/{id}`, `/api/v1/reservas/{id}/check-in`, `/api/v1/reservas/{id}/cancelar` | `ADMINISTRADOR`, `OPERADOR` | Gestión de reservas y check-in |
| `POST` | `/api/sesiones/entradas` | `ADMINISTRADOR`, `OPERADOR` | Registro de entrada de vehículo |
| `GET` | `/api/sesiones` (`?activas=false`), `/api/sesiones/{ticket}`, `/api/sesiones/buscar-placa?placa=...` | `ADMINISTRADOR`, `OPERADOR` | Consulta de sesiones activas/históricas y búsqueda por placa |
| `POST` | `/api/sesiones/{ticket}/salida` | `ADMINISTRADOR`, `OPERADOR` | Salida de vehículo e integración con facturación |
| `POST` | `/api/sesiones/{ticket}/traslado` | `ADMINISTRADOR`, `OPERADOR` | Traslado de espacio dentro del parqueadero |
| `PUT` | `/api/sesiones/{ticket}/placa` | `ADMINISTRADOR`, `OPERADOR` | Corrección de placa en sesión |
| `POST` | `/api/sesiones/{ticket}/anular` | `ADMINISTRADOR` | Anulación administrativa de sesión |

---

## Variables de entorno

Copia `.env.example` a `.env` antes de levantar el stack independiente si deseas personalizar valores.

| Variable | Valor por defecto (`application.properties`) | Descripción |
| --- | --- | --- |
| `PORT` | `8080` | Puerto HTTP del servicio |
| `PARKING_PG_PORT` | `55432` (en `docker-compose.yml`) | Puerto host expuesto para PostgreSQL |
| `PARKING_SERVER_ADDRESS` | `127.0.0.1` (`0.0.0.0` en perfil `docker`) | Dirección de escucha del servidor embebido |
| `PARKING_DB_HOST` | `localhost` | Host de PostgreSQL |
| `PARKING_DB_PORT` | `5432` | Puerto de PostgreSQL |
| `PARKING_DB_NAME` | `db_parking` | Nombre de la base de datos |
| `PARKING_DB_USERNAME` | `parking_app` | Usuario de runtime |
| `PARKING_DB_PASSWORD` | `parking_app_dev_only` | Contraseña de runtime |
| `PARKING_FLYWAY_ENABLED` | `false` (`true` en perfil `docker`) | Habilita ejecución de Flyway al iniciar |
| `PARKING_DB_MIGRATION_USERNAME` | - | Usuario migrador de Flyway |
| `PARKING_DB_MIGRATION_PASSWORD` | - | Contraseña del usuario migrador |
| `IDENTITY_JWT_ISSUER` | `https://identity.parkflow.local` | Emisor esperado en los JWT |
| `IDENTITY_JWT_AUDIENCE` | `parkflow-api` | Audiencia requerida en los JWT |
| `IDENTITY_JWKS_URI` | `http://127.0.0.1:8081/.well-known/jwks.json` | URL JWKS de `parkflow-identity-service` (`http://host.docker.internal:8081/.well-known/jwks.json` en compose standalone) |
| `BILLING_SERVICE_URL` | `http://127.0.0.1:18082` | URL base de `parkflow-billing-service` (`http://host.docker.internal:8083` en compose standalone) |
| `PARKFLOW_CORS_ALLOWED_ORIGINS` | `http://localhost:5173,http://127.0.0.1:5173,http://localhost,http://127.0.0.1` (en `.env.example`) | Orígenes CORS permitidos |

---

## Ejecución con Docker (modo independiente)

1. Preparar variables de entorno (opcional):

```powershell
Copy-Item .env.example .env
```

2. Construir y levantar PostgreSQL + `parkflow-parking-service`:

```powershell
docker compose up -d --build
```

3. Verificar el estado del servicio:

```powershell
Invoke-RestMethod http://localhost:8080/api/v1/health
Invoke-RestMethod http://localhost:8080/actuator/health
```

> Nota: Para validar tokens JWT y liquidar salidas en modo independiente, asegúrate de tener corriendo `parkflow-identity-service` en el puerto `8081` y `parkflow-billing-service` en el puerto `8083` (o ajusta `IDENTITY_JWKS_URI` y `BILLING_SERVICE_URL` en `.env`).

---

## Ejecución de pruebas con Maven

### Localmente (Windows PowerShell)

```powershell
.\mvnw.cmd test
```

### En Linux / macOS

```bash
./mvnw test
```

### En contenedor Maven (Java 21)

```powershell
docker run --rm -v "${PWD}:/app" -w /app maven:3.9-eclipse-temurin-21 mvn -B test
```

> Nota: si ejecutas Maven dentro de un contenedor sin acceso al socket de Docker, las pruebas basadas en Testcontainers se omiten automáticamente manteniendo el `BUILD SUCCESS` para el resto de la suite.
