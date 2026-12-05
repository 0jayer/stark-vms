# DTO Package — README

**Package:** `com.stark.vms_backend.dto`  
**Path:** `src/main/java/com/stark/vms_backend/dto/`  
**Purpose:** Data Transfer Objects. These are the shapes of data entering (request DTOs) and leaving (response DTOs) the API. They are **not** JPA entities — they carry no persistence annotations.

> **DTO** stands for **Data Transfer Object** — a design pattern that separates the data exposed by an API from the internal domain model (entities). This means you can change your database schema without breaking your API contract, and vice versa.

```
dto/
├── AccountResponse.java          — Java record (current user info)
├── AssignDriverRequest.java      — Java record (nullable driverId for vehicle assignment)
├── ChangePasswordRequest.java    — Java record (current & new password)
├── DashboardSummaryResponse.java — Java record (aggregated dashboard counts, totals, urgent docs, recent maintenance)
├── DriverRequest.java            — Java record (inbound driver create/update payload)
├── DriverResponse.java           — Java record (outbound driver payload)
├── ErrorResponse.java            — POJO + static factories (outbound error payload)
├── ForgotPasswordRequest.java    — Java record (email for reset code)
├── LoginRequest.java             — Java record (inbound auth credentials)
├── LoginResponse.java            — Java record (outbound JWT response)
├── MaintenanceRecordRequest.java — Java record (inbound maintenance payload)
├── MaintenanceRecordResponse.java— Java record (outbound maintenance payload)
├── PagedResponse.java            — Generic Java record (paginated list wrapper)
├── ResetPasswordRequest.java     — Java record (email, code, newPassword)
├── SignupRequest.java            — Java record (username, email, password)
├── VehicleDocumentResponse.java  — Java record (outbound document metadata + expiryStatus)
├── VehicleRequest.java           — POJO (inbound vehicle create/update payload)
├── VehicleResponse.java          — Java record (outbound vehicle payload with optional driver info)
└── package-info.java             — Package declaration only
```

---

## Files

### `LoginRequest.java` — Java Record (Request DTO)

**What it does:** Carries the credentials a client sends to `POST /api/auth/login`.

**Fields (record components):**
- `String username` — `@NotBlank(message = "Username is required")`
- `String password` — `@NotBlank(message = "Password is required")`

**Type:** Java `record` — immutable, auto-generated canonical constructor, `username()`, `password()`, `equals`, `hashCode`, `toString`.

**Validation:** Bean Validation (`@NotBlank`) is enforced via `@Valid` in `AuthController.login()`; blank values trigger `400 Bad Request` with `fieldErrors`.

**Input to:** `AuthController.login()` → `AuthServiceImpl.login()`  
**Serialisation:** Jackson deserialises the JSON request body into this record.

**Example JSON:**
```json
{ "username": "admin", "password": "secret" }
```

---

### `LoginResponse.java` — Java Record (Response DTO)

**What it does:** The response body returned by a successful login.

**Fields (record components):**
- `String token` — the signed JWT
- `String tokenType` — `"Bearer"`
- `long expiresIn` — lifetime in seconds

**Type:** Java `record` (accessors: `token()`, `tokenType()`, `expiresIn()`)

**Produced by:** `AuthServiceImpl.login()` via `TokenService`  
**Returned from:** `AuthController.login()` as HTTP `200 OK`

**Example JSON:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "tokenType": "Bearer",
  "expiresIn": 3600
}
```

---

### `VehicleRequest.java` — POJO (Request DTO)

**What it does:** Carries the data a client sends when creating or updating a vehicle (`POST /api/vehicles` or `PUT /api/vehicles/{id}`).

**Fields & Validation annotations:**
- `String vehicleNumber` — `@NotBlank(message = "Vehicle number is required")`, `@Size(max = 50, message = "Vehicle number must not exceed 50 characters")`
- `String company` — `@NotBlank(message = "Company is required")`, `@Size(max = 100, message = "Company must not exceed 100 characters")`
- `String type` — `@NotBlank(message = "Type is required")`, `@Size(max = 50, message = "Type must not exceed 50 characters")`
- `String brand` — `@NotBlank(message = "Brand is required")`, `@Size(max = 50, message = "Brand must not exceed 50 characters")`
- `String model` — `@NotBlank(message = "Model is required")`, `@Size(max = 50, message = "Model must not exceed 50 characters")`
- `VehicleStatus status` — `@NotNull(message = "Status is required")` (`ACTIVE`, `INACTIVE`, or `MAINTENANCE`)

**Type:** Plain class (POJO), **not** a record — mutable with standard getters/setters, a no-arg constructor `VehicleRequest()`, and an all-args constructor `VehicleRequest(vehicleNumber, company, type, brand, model, status)` (useful in tests).

**Input to:** `VehicleController` (`@Valid` on `create` and `update`) → `VehicleServiceImpl` → `DefaultVehicleMapper`

**Example JSON:**
```json
{
  "vehicleNumber": "ABC-123",
  "company": "Acme Logistics",
  "type": "Truck",
  "brand": "Ford",
  "model": "F-150",
  "status": "ACTIVE"
}
```

---

### `VehicleResponse.java` — Java Record (Response DTO)

**What it does:** The shape of vehicle data returned by any vehicle endpoint.

**Fields (record components):**
- `Long id`
- `String vehicleNumber`
- `String company`
- `String type`
- `String brand`
- `String model`
- `VehicleStatus status`

**Type:** Java `record` — **converted to record during the SOLID refactor**.

> ⚠️ **Important:** Because this is a record, use **accessor methods without `get`**: `id()`, `vehicleNumber()`, `company()`, `type()`, `brand()`, `model()`, `status()`. Do NOT use `getId()` etc. — those don't exist on records.

**Produced by:** `DefaultVehicleMapper.toResponse(Vehicle)`  
**Returned from:** all `VehicleController` endpoints

**Example JSON:**
```json
{
  "id": 1,
  "vehicleNumber": "ABC-123",
  "company": "Acme Logistics",
  "type": "Truck",
  "brand": "Ford",
  "model": "F-150",
  "status": "ACTIVE"
}
```

---

### `ErrorResponse.java` — POJO (Response DTO)

**What it does:** The standard error body returned for all API errors (4xx, 5xx). Annotated with `@JsonInclude(JsonInclude.Include.NON_NULL)` so null fields (such as `fieldErrors` on non-validation errors) are omitted from JSON output.

**Fields:**
- `Instant timestamp` — when the error occurred (set to `Instant.now()` by factories)
- `int status` — numeric HTTP status code (e.g., `404`)
- `String error` — HTTP status reason phrase (`status.getReasonPhrase()`, e.g., `"Not Found"`)
- `String message` — human-readable error description
- `Map<String, String> fieldErrors` *(optional)* — field-level validation errors (included only when non-null)

**Constructors:** No-arg constructor, 4-arg constructor (sets `fieldErrors = null`), and 5-arg constructor.

**Static factory methods (preferred):**
- `ErrorResponse.of(HttpStatus status, String message)` — creates an `ErrorResponse` with `timestamp = Instant.now()`, `fieldErrors = null`
- `ErrorResponse.of(HttpStatus status, String message, Map<String, String> fieldErrors)` — same with `fieldErrors` map

**Used by:**
- `GlobalExceptionHandler` — all exception → response conversions
- `JsonAuthenticationEntryPoint` — 401 JSON for unauthenticated requests hitting secured endpoints
- `VehicleController` — local `DataIntegrityViolationException` handler (`409 Conflict`)

**Example JSON (non-validation error, `fieldErrors` omitted):**
```json
{
  "timestamp": "2025-06-15T10:30:00Z",
  "status": 404,
  "error": "Not Found",
  "message": "Vehicle not found with id: 42"
}
```

---

## Summary Table

| DTO | Type | Direction | Used By |
|---|---|---|---|
| `LoginRequest` | record | Inbound | `AuthController`, `AuthServiceImpl` |
| `LoginResponse` | record | Outbound | `AuthController`, `AuthServiceImpl` |
| `VehicleRequest` | POJO | Inbound | `VehicleController`, `VehicleServiceImpl`, `DefaultVehicleMapper` |
| `VehicleResponse` | record | Outbound | `VehicleController`, `VehicleServiceImpl`, `DefaultVehicleMapper` |
| `ErrorResponse` | POJO + factories | Outbound (errors) | `GlobalExceptionHandler`, `JsonAuthenticationEntryPoint`, `VehicleController` |

---

## SOLID Notes

- **SRP** — Each DTO has one job: carry data in one direction for one domain concept.
- **OCP** — Adding a new field to `VehicleResponse` only requires updating `DefaultVehicleMapper.toResponse()`; the controller and handler don't change.
- **DIP** — Controllers and services depend on DTOs (not on entities), keeping the API contract stable even if the entity schema changes.

---

## Key Patterns & Notes for Future Sessions

- **Records vs POJOs:** `LoginRequest`, `LoginResponse`, and `VehicleResponse` are Java `record`s (immutable; use `field()` accessors, not `getField()`). `VehicleRequest` and `ErrorResponse` are mutable POJOs with no-arg constructors and standard getters/setters.
- **Bean Validation is active on controllers:** Both `AuthController.login(@Valid ...)` and `VehicleController.create`/`update(@Valid ...)` enforce the `@NotBlank`, `@NotNull`, and `@Size` constraints on `LoginRequest` and `VehicleRequest`, returning `400 Bad Request` with `fieldErrors` before the service layer is called.
- **`ErrorResponse.of(...)` is the preferred construction path** — do not call `new ErrorResponse(...)` directly inside handlers; use the static factory methods.
- **`VehicleResponse` is immutable** — it cannot be modified after construction. If a field needs to change, build a new record.
