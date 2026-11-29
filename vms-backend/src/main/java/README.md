# VMS Backend — Source Index (`src/main/java`)

> **Purpose for new sessions:** Start here to understand the entire `vms-backend` codebase without reading individual `.java` files. Each package has a verified `*_README.md` covering its classes, contracts, dependencies, SOLID design, and tests.

**Entry point:** `com.stark.vms_backend.VmsBackendApplication` (`@SpringBootApplication`)

---

## Package READMEs (7 Packages)

| Package | README | Summary of What Lives Here |
|---|---|---|
| `config` | [`CONFIG_README.md`](com/stark/vms_backend/config/CONFIG_README.md) | Spring Security filter chain (`SecurityConfig`), JWT HS256 crypto & BCrypt (`JwtCryptoConfig`), JSON 401 handler (`JsonAuthenticationEntryPoint`), global CORS (`CorsConfig`), and startup admin seeding (`AdminSeeder`). |
| `controller` | [`CONTROLLER_README.md`](com/stark/vms_backend/controller/CONTROLLER_README.md) | Thin REST adapters: `AuthController` (`POST /api/auth/login`), `VehicleController` (JWT-protected CRUD on `/api/vehicles/**` + local 409 handler), `HealthController` (`GET /api/health`), and `@WebMvcTest` slice boilerplate. |
| `dto` | [`DTO_README.md`](com/stark/vms_backend/dto/DTO_README.md) | API request/response contracts: `LoginRequest` (record), `LoginResponse` (record), `VehicleRequest` (validated POJO), `VehicleResponse` (record), and `ErrorResponse` (`@JsonInclude(NON_NULL)` POJO + `of(...)` factories). |
| `entity` | [`ENTITY_README.md`](com/stark/vms_backend/entity/ENTITY_README.md) | JPA entities & enums: `AppUser` (`app_users`, read-only getters), `Vehicle` (`vehicles`, `uk_vehicles_vehicle_number` unique constraint, `EnumType.STRING` status), and `VehicleStatus` (`ACTIVE`, `MAINTENANCE`, `INACTIVE`). |
| `exception` | [`EXCEPTION_README.md`](com/stark/vms_backend/exception/EXCEPTION_README.md) | Typed exception hierarchy (`ApiException` → `InvalidCredentialsException` 401, `VehicleNotFoundException` 404, `DuplicateVehicleNumberException` 409) and `GlobalExceptionHandler` (`@RestControllerAdvice` with 6 handlers). |
| `repository` | [`REPOSITORY_README.md`](com/stark/vms_backend/repository/REPOSITORY_README.md) | Spring Data JPA interfaces: `AppUserRepository` (`findByUsername`) and `VehicleRepository` (`existsByVehicleNumber`, `existsByVehicleNumberAndIdNot`). |
| `service` | [`SERVICE_README.md`](com/stark/vms_backend/service/SERVICE_README.md) | Business logic in 3 SOLID clusters: **Auth** (`AuthService`/`AuthServiceImpl`, `TokenService`/`JwtTokenService`), **Vehicle** (`VehicleService`/`VehicleServiceImpl`, `VehicleNumberNormalizer`/`DefaultVehicleNumberNormalizer`, `VehicleMapper`/`DefaultVehicleMapper`), **Health** (`HealthCheck`/`DatabaseHealthCheck`, `HealthService`/`HealthServiceImpl`). |

---

## Architecture & Request Flow

```
HTTP Request
  ├── SecurityConfig (Stateless JWT Resource Server, CORS, CSRF disabled)
  │     ├── Public:  POST /api/auth/login, GET /api/health, OPTIONS /**
  │     ├── Secured: /api/vehicles/**  (401 via JsonAuthenticationEntryPoint if invalid/missing)
  │     └── Other:   denyAll()
  │
  ├── Controller (@Valid DTOs, thin HTTP adapter)
  │     └── Exceptions → VehicleController (local 409) or GlobalExceptionHandler → ErrorResponse
  │
  ├── Service (Interfaces + Impl; VehicleServiceImpl is @Transactional)
  │     └── Normalization (VehicleNumberNormalizer) & Mapping (VehicleMapper)
  │
  └── Repository (Spring Data JPA) ──► Entity (JPA) ──► Database
```

---

## Key Conventions for Future Sessions

- **Spring Boot 4 / Jackson 3 imports:** Use `org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest`, `org.springframework.test.context.bean.override.mockito.MockitoBean`, and `tools.jackson.databind.ObjectMapper`.
- **Records vs POJOs:** `LoginRequest`, `LoginResponse`, `VehicleResponse`, and `HealthService.HealthReport` are Java `record`s (use `field()` accessors, not `getField()`). `VehicleRequest` and `ErrorResponse` are mutable POJOs.
- **Required environment variables** (via `application.properties`): `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET` (≥ 32 UTF-8 bytes), `ADMIN_USERNAME`, `ADMIN_PASSWORD`. Optional: `APP_CORS_ALLOWED_ORIGINS` (defaults to `http://localhost:*,http://127.0.0.1:*`).
- **Tests:** 59 unit/slice/integration tests across `config/` (8), `controller/` (18), `exception/` (4), and `service/` (29). `@WebMvcTest` classes importing `SecurityConfig` must set `app.jwt.secret` (≥ 32 chars) via `@TestPropertySource`.

