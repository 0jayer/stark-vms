# `controller/` Package — VMS Backend

> **Purpose for new sessions:** This document fully describes every file in
> `vms-backend/src/main/java/com/stark/vms_backend/controller/`.
> Read this before modifying any REST endpoint, adding a new route, or touching security rules.

## Overview

Controllers are **thin HTTP adapters only**. They:
- Accept HTTP requests and validate input (`@Valid`)
- Delegate all business logic to service interfaces
- Return typed `ResponseEntity<T>` responses
- Own no business rules themselves

All controllers are protected by `SecurityConfig`. See [`CONFIG_README.md`](../config/CONFIG_README.md)
for the authorization route table.

```
controller/
├── AccountController.java         — GET /api/account, PUT /api/account/password (JWT-protected)
├── AuthController.java            — POST /api/auth/{login,signup,forgot-password,reset-password}
├── DashboardController.java       — GET /api/dashboard/summary (JWT-protected)
├── DriverController.java          — Full CRUD on /api/drivers/** (JWT-protected)
├── MaintenanceController.java     — /api/vehicles/{id}/maintenance & /api/maintenance/{id} (JWT-protected)
├── VehicleController.java         — Full CRUD + search/pagination + driver assignment on /api/vehicles/** (JWT-protected)
├── VehicleDocumentController.java — /api/vehicles/{id}/documents & /api/documents/{id}[/download] (JWT-protected)
├── HealthController.java          — GET /api/health (public)
└── package-info.java              — Package declaration only
```

---

## `@WebMvcTest` pattern for all controller tests

Every controller test slice follows this boilerplate. **New sessions must follow it exactly.**

```java
@WebMvcTest(XController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class XControllerTest { ... }
```

| Annotation | Why required |
|---|---|
| `@WebMvcTest` | Loads only MVC layer; no DB, no full context |
| `@Import(SecurityConfig.class)` | Brings in JWT filter + route rules |
| `@Import(GlobalExceptionHandler.class)` | Brings in `@RestControllerAdvice` error mapping |
| `@TestPropertySource(...)` | Satisfies `JwtCryptoConfig`'s ≥ 32-char secret validation |
| `@MockitoBean` on each service | Prevents Spring from trying to wire real service beans (`org.springframework.test.context.bean.override.mockito.MockitoBean`) |
| `@WithMockUser` (vehicle tests only) | Bypasses JWT filter for endpoints that require auth |

> **Spring Boot 4 imports in tests:** Use `org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest`
> and `tools.jackson.databind.ObjectMapper` (Jackson 3). `SecurityConfig` automatically `@Import`s
> `JwtCryptoConfig` and `JsonAuthenticationEntryPoint`.

---

## 1. `AuthController.java`

**File:** `controller/AuthController.java`  
**Base URL:** `/api/auth`  
**Security:** Public (no token required)

### Endpoints

#### `POST /api/auth/login`

| Item | Detail |
|---|---|
| Request body | `LoginRequest` (`record`) JSON — `username` (`@NotBlank`, accepts username or email), `password` (`@NotBlank`) |
| Validation | `@Valid` — returns `400` with `fieldErrors` map if blank fields |
| Happy path | Returns `200 OK` with `LoginResponse` (`record(String token, String tokenType, long expiresIn)` — `expiresIn` in seconds) |
| Failure path | `AuthService` throws `InvalidCredentialsException` → `GlobalExceptionHandler` returns `401` |

#### `POST /api/auth/signup`

| Item | Detail |
|---|---|
| Request body | `SignupRequest` (`record`) JSON — `username` (`@NotBlank`, 3–50), `email` (`@NotBlank`, `@Email`, ≤ 100), `password` (`@NotBlank`, 6–100) |
| Validation | `@Valid` — returns `400` with `fieldErrors` map |
| Happy path | Returns `201 Created` with `LoginResponse` |
| Failure path | `DuplicateUsernameException` or `DuplicateEmailException` → `GlobalExceptionHandler` returns `409 Conflict` |

#### `POST /api/auth/forgot-password`

| Item | Detail |
|---|---|
| Request body | `ForgotPasswordRequest` (`record`) JSON — `email` (`@NotBlank`, `@Email`) |
| Validation | `@Valid` — returns `400` with `fieldErrors` map |
| Happy path | Returns `200 OK` (silent no-op if email is unknown) |

#### `POST /api/auth/reset-password`

| Item | Detail |
|---|---|
| Request body | `ResetPasswordRequest` (`record`) JSON — `email` (`@NotBlank`, `@Email`), `code` (`@NotBlank`), `newPassword` (`@NotBlank`, 6–100) |
| Validation | `@Valid` — returns `400` with `fieldErrors` map |
| Happy path | Returns `200 OK` |
| Failure path | `InvalidResetTokenException` → `GlobalExceptionHandler` returns `400 Bad Request` |

**Request JSON example:**
```json
{ "username": "admin", "password": "secret" }
```

**Response JSON example (200 OK):**
```json
{ "token": "eyJ...", "tokenType": "Bearer", "expiresIn": 3600 }
```

**Error response (401):**
```json
{ "timestamp": "...", "status": 401, "error": "Unauthorized", "message": "Invalid username or password" }
```

### Dependencies (injected)
| Dependency | Interface |
|---|---|
| `AuthService` | Interface — implemented by `AuthServiceImpl` |
| `PasswordResetService` | Interface — implemented by `PasswordResetServiceImpl` |

### SOLID notes
- **SRP ✅** — sole responsibility: HTTP auth routing. No credential logic.
- **DIP ✅** — depends on `AuthService` and `PasswordResetService` interfaces.

### Test coverage
`controller/AuthControllerTest.java` — 14 tests:
1. Valid credentials → 200 with token
2. Wrong credentials → 401 JSON
3. Empty login body → 400 with `fieldErrors`
4. No token on `/api/vehicles` → 401 JSON
5. Invalid token on `/api/vehicles` → 401 JSON
6. Signup valid → 201 with token
7. Signup invalid fields → 400 with `fieldErrors`
8. Signup duplicate username → 409 JSON
9. Signup duplicate email → 409 JSON
10. Forgot password valid email → 200
11. Forgot password invalid email → 400 with `fieldErrors`
12. Reset password valid → 200
13. Reset password invalid code → 400 JSON
14. Reset password blank fields → 400 with `fieldErrors`

> **Note:** `AuthControllerTest` loads both `AuthController` and `VehicleController`
> (`@WebMvcTest({AuthController.class, VehicleController.class})`) because it also
> tests that the JWT filter blocks unauthenticated access to `/api/vehicles`.

---

## 2. `VehicleController.java`

**File:** `controller/VehicleController.java`  
**Base URL:** `/api/vehicles`  
**Security:** ✅ All endpoints require a valid JWT Bearer token

### Endpoints

| Method | Path | Handler | Input | Success response |
|---|---|---|---|---|
| `POST` | `/api/vehicles` | `create` | `VehicleRequest` body (validated) | `201 Created` + `VehicleResponse` |
| `GET` | `/api/vehicles` | `list` | — | `200 OK` + `List<VehicleResponse>` |
| `GET` | `/api/vehicles/{id}` | `getById` | `{id}` path var | `200 OK` + `VehicleResponse` |
| `PUT` | `/api/vehicles/{id}` | `update` | `{id}` + `VehicleRequest` body | `200 OK` + `VehicleResponse` |
| `DELETE` | `/api/vehicles/{id}` | `delete` | `{id}` path var | `204 No Content` |

### `VehicleRequest` fields (mutable POJO with no-arg & all-args constructors; all validated)

| Field | Constraint | Notes |
|---|---|---|
| `vehicleNumber` | `@NotBlank`, `@Size(max=50)` | Normalized to `UPPER CASE`, trimmed by `VehicleServiceImpl` |
| `company` | `@NotBlank`, `@Size(max=100)` | — |
| `type` | `@NotBlank`, `@Size(max=50)` | e.g. Truck, Van |
| `brand` | `@NotBlank`, `@Size(max=50)` | e.g. Ford, Mercedes |
| `model` | `@NotBlank`, `@Size(max=50)` | e.g. F-150 |
| `status` | `@NotNull`, `VehicleStatus` enum | `ACTIVE`, `INACTIVE`, or `MAINTENANCE` |

### `VehicleResponse` fields (immutable Java `record`)
`Long id`, `String vehicleNumber`, `String company`, `String type`, `String brand`, `String model`, `VehicleStatus status`

### Error responses handled by this controller

| Exception | Handler | Status | Message |
|---|---|---|---|
| `DataIntegrityViolationException` | Local `@ExceptionHandler` in this class | `409 Conflict` | `"A vehicle with this vehicle number already exists"` |

> **Why local?** This message is vehicle-domain-specific. `GlobalExceptionHandler` returns
> a generic conflict message; this controller overrides it with the vehicle-specific wording.
> The local handler takes priority over `GlobalExceptionHandler` for requests within this controller.

### Error responses handled by `GlobalExceptionHandler`

All errors return `ErrorResponse` (`@JsonInclude(NON_NULL)`, so `fieldErrors` is omitted unless present):

| Exception | Status | Trigger |
|---|---|---|
| `DuplicateVehicleNumberException` | `409 Conflict` | Service finds duplicate vehicle number (extends `ApiException`) |
| `VehicleNotFoundException` | `404 Not Found` | Service can't find vehicle by ID (extends `ApiException`) |
| `MethodArgumentNotValidException` | `400 Bad Request` | `@Valid` fails on request body (includes `fieldErrors` map) |
| `HttpMessageNotReadableException` | `400 Bad Request` | Malformed JSON or invalid enum value (e.g. `"status": "FLYING"`) |
| `MethodArgumentTypeMismatchException` | `400 Bad Request` | Invalid path variable type (e.g. non-numeric `{id}`) |
| `Exception` (fallback) | `500 Internal Server Error` | Any unhandled exception |

### Dependencies (injected)
| Dependency | Interface |
|---|---|
| `VehicleService` | Interface — implemented by `VehicleServiceImpl` |

### SOLID notes
- **SRP ✅** — sole responsibility: HTTP vehicle routing.
- **DIP ✅** — depends on `VehicleService` interface.
- Local `@ExceptionHandler(DataIntegrityViolationException.class)` owns the **vehicle-specific** DB-level duplicate message; `GlobalExceptionHandler` owns the generic fallback.

### Test coverage
`controller/VehicleControllerTest.java` — 11 tests:
1. `POST` valid → 201
2. `POST` invalid fields → 400 with `fieldErrors`
3. `POST` duplicate number (service) → 409
4. `POST` duplicate number (DB) → 409 vehicle-specific message
5. `POST` bad enum value → 400
6. `GET` list → 200 with array
7. `GET /{id}` existing → 200
8. `GET /{id}` missing → 404
9. `PUT /{id}` valid → 200
10. `DELETE /{id}` existing → 204
11. `DELETE /{id}` missing → 404

---

## 3. `HealthController.java`

**File:** `controller/HealthController.java`  
**Base URL:** `/api`  
**Security:** Public (no token required)

### Endpoints

#### `GET /api/health`

Delegates to `HealthService.check()` and returns `ResponseEntity<Map<String, String>>` with
`report.details()`. `HealthServiceImpl` aggregates all registered `HealthCheck` beans
(currently only `DatabaseHealthCheck`).

| `HealthService.HealthReport.healthy()` | HTTP status | Body `status` field |
|---|---|---|
| `true` | `200 OK` | `"UP"` |
| `false` | `503 Service Unavailable` | `"DOWN"` |

**Response JSON example (all healthy):**
```json
{ "status": "UP", "database": "UP" }
```

**Response JSON example (database down):**
```json
{ "status": "DOWN", "database": "DOWN" }
```

> Adding a new health probe (e.g. cache, external API) requires only creating a new
> `@Component` implementing `HealthCheck`. `HealthController` and `HealthServiceImpl` require no changes (OCP).

### Dependencies (injected)
| Dependency | Interface |
|---|---|
| `HealthService` | Interface — implemented by `HealthServiceImpl` |

### SOLID notes
- **SRP ✅** — sole responsibility: HTTP health routing.
- **DIP ✅** — depends on `HealthService` interface, not any database class directly.
- Refactored from directly injecting `JdbcTemplate` and running `"SELECT 1"` inline.

### Test coverage
`controller/HealthControllerTest.java` — 2 tests:
1. All probes healthy → 200 with `status: UP`
2. Any probe down → 503 with `status: DOWN`

---

## API summary

| Method | URL | Auth | Purpose |
|---|---|---|---|
| `POST` | `/api/auth/login` | ❌ | Authenticate and receive JWT |
| `POST` | `/api/auth/signup` | ❌ | Register user and receive JWT |
| `POST` | `/api/auth/forgot-password` | ❌ | Request 6-digit password reset code |
| `POST` | `/api/auth/reset-password` | ❌ | Reset password with 6-digit code |
| `GET` | `/api/health` | ❌ | Liveness/readiness probe |
| `POST` | `/api/vehicles` | ✅ JWT | Create vehicle |
| `GET` | `/api/vehicles` | ✅ JWT | List all vehicles |
| `GET` | `/api/vehicles/{id}` | ✅ JWT | Get vehicle by ID |
| `PUT` | `/api/vehicles/{id}` | ✅ JWT | Update vehicle |
| `PATCH` | `/api/vehicles/{id}/driver` | ✅ JWT | Assign or unassign vehicle driver |
| `DELETE` | `/api/vehicles/{id}` | ✅ JWT | Delete vehicle |
| `POST` | `/api/drivers` | ✅ JWT | Create driver |
| `GET` | `/api/drivers` | ✅ JWT | List all drivers |
| `GET` | `/api/drivers/{id}` | ✅ JWT | Get driver by ID |
| `PUT` | `/api/drivers/{id}` | ✅ JWT | Update driver |
| `DELETE` | `/api/drivers/{id}` | ✅ JWT | Delete driver (unassigns vehicles) |
| `GET` | `/api/account` | ✅ JWT | Get current authenticated user info |
| `PUT` | `/api/account/password` | ✅ JWT | Change current user's password |
| `GET` | `/api/vehicles/{id}/maintenance` | ✅ JWT | List maintenance records for vehicle |
| `POST` | `/api/vehicles/{id}/maintenance` | ✅ JWT | Add maintenance record for vehicle |
| `PUT` | `/api/maintenance/{id}` | ✅ JWT | Update maintenance record |
| `DELETE` | `/api/maintenance/{id}` | ✅ JWT | Delete maintenance record |
| `POST` | `/api/vehicles/{id}/documents` | ✅ JWT | Multipart upload vehicle document |
| `GET` | `/api/vehicles/{id}/documents` | ✅ JWT | List documents for vehicle (with expiry status) |
| `GET` | `/api/documents/{id}/download` | ✅ JWT | Download document file bytes |
| `DELETE` | `/api/documents/{id}` | ✅ JWT | Delete vehicle document |
| `GET` | `/api/dashboard/summary` | ✅ JWT | Aggregated fleet, driver, document, and maintenance summary |

