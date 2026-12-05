# Service Package — README

**Package:** `com.stark.vms_backend.service`  
**Path:** `src/main/java/com/stark/vms_backend/service/`  
**Purpose:** All business logic lives here. Each concern is split into an interface + an implementation following SOLID principles (SRP, OCP, DIP).

---

## Overview

The service layer is organised into three functional clusters:

| Cluster | Interfaces | Implementations / Components |
|---|---|---|
| **Auth** | `AuthService`, `TokenService`, `PasswordResetService`, `ResetCodeSender`, `AccountService` | `AuthServiceImpl`, `JwtTokenService`, `PasswordResetServiceImpl`, `LoggingResetCodeSender`, `SmtpResetCodeSender`, `AccountServiceImpl` |
| **Vehicle** | `VehicleService`, `VehicleNumberNormalizer`, `VehicleMapper` | `VehicleServiceImpl`, `DefaultVehicleNumberNormalizer`, `DefaultVehicleMapper` |
| **Driver** | `DriverService` | `DriverServiceImpl` |
| **Maintenance** | `MaintenanceService` | `MaintenanceServiceImpl` |
| **Document** | `VehicleDocumentService` | `VehicleDocumentServiceImpl`, `DocumentExpiryEvaluator` |
| **Dashboard** | `DashboardService` | `DashboardServiceImpl` |
| **Health** | `HealthCheck`, `HealthService` | `DatabaseHealthCheck`, `HealthServiceImpl` |

---

## Auth Cluster

### `AuthService.java` — Interface

**What it does:** Defines the authentication contract.  
**Input:** `LoginRequest(String username, String password)`  
**Output:** `LoginResponse(String token, String tokenType, long expiresIn)`  
**Method:** `LoginResponse login(LoginRequest request)`  
**Dependencies:** None (pure interface)  
**SOLID:** DIP — controllers depend on this interface, not the implementation.

---

### `AuthServiceImpl.java` — `@Service`

**What it does:** Implements `AuthService`. Verifies user credentials and delegates token creation to `TokenService`.

**Dependencies injected:**
- `AppUserRepository` — looks up user by username
- `PasswordEncoder` — compares raw password to stored hash
- `TokenService` — creates the JWT

**Flow:**
1. Trims `request.username()` and calls `users.findByUsername(...)` — throws `InvalidCredentialsException` if not found
2. `passwordEncoder.matches(request.password(), user.getPasswordHash())` — throws `InvalidCredentialsException` if mismatch
3. Delegates to `tokenService.generateToken(user)` → builds `LoginResponse(token, getTokenType(), getExpiresIn())`

> **Note:** `AuthServiceImpl` has no `@Transactional` annotation; `findByUsername` uses Spring Data JPA's default repository-level transaction.

**Input:** `LoginRequest`  
**Output:** `LoginResponse`  
**Throws:** `InvalidCredentialsException` (HTTP 401)  
**SOLID:** SRP — only handles credential verification, not token creation.  
**Test file:** `AuthServiceImplTest.java` (4 tests)

---

### `TokenService.java` — Interface

**What it does:** Defines the token-generation contract, decoupled from JWT specifics.  
**Methods:**
- `String generateToken(AppUser user)` — returns a signed token string
- `String getTokenType()` — returns the scheme name (e.g., `"Bearer"`)
- `long getExpiresIn()` — returns lifetime in seconds

**Dependencies:** None (pure interface)  
**SOLID:** OCP — swap to another token format (e.g., opaque tokens) without touching `AuthServiceImpl`.

---

### `JwtTokenService.java` — `@Service`

**What it does:** Implements `TokenService` using Spring Security OAuth2 `JwtEncoder` with HMAC-SHA256 (HS256).

**Dependencies injected:**
- `JwtEncoder` — signs and serialises the JWT (provided by `JwtCryptoConfig`)
- `@Value("${app.jwt.expiration-minutes}")` — configures token lifetime

**Token claims built:**
- `sub` = `user.getUsername()`
- `iat` = now
- `exp` = now + expiration-minutes

**Output:** Compact serialised JWT string  
**`getTokenType()`:** returns `"Bearer"`  
**`getExpiresIn()`:** returns `expirationMinutes * 60` (seconds)  
**SOLID:** SRP — only JWT concerns; expiry config is externalised to `application.properties`.  
**Test file:** `JwtTokenServiceTest.java` (4 tests)

---

### `PasswordResetService.java` & `PasswordResetServiceImpl.java`

**What it does:** Generates single-use 6-digit password reset codes (`SecureRandom`), stores their SHA-256 hash in `password_reset_tokens` with a 15-minute TTL, delegates delivery to `ResetCodeSender`, and verifies codes with constant-time `MessageDigest.isEqual` in `resetPassword(...)`.
**Test file:** `PasswordResetServiceImplTest.java` (5 tests)

---

### `ResetCodeSender.java` — Interface (`LoggingResetCodeSender` / `SmtpResetCodeSender`)

- **`SmtpResetCodeSender`:** Active when `spring.mail.host` (`MAIL_HOST`) is non-blank; sends a `SimpleMailMessage` via `JavaMailSender` from `app.mail.from` (`MAIL_FROM`). **Test file:** `SmtpResetCodeSenderTest.java` (1 test).
- **`LoggingResetCodeSender`:** Fallback active when `spring.mail.host` is blank; logs the 6-digit code to the server console for local dev/tests.

---

## Vehicle Cluster

### `VehicleService.java` — Interface

**What it does:** Defines the full CRUD contract for vehicles.  
**Methods:**

| Method | Input | Output |
|---|---|---|
| `create(VehicleRequest)` | request DTO | `VehicleResponse` |
| `list()` | — | `List<VehicleResponse>` |
| `getById(Long id)` | vehicle ID | `VehicleResponse` |
| `update(Long id, VehicleRequest)` | ID + request DTO | `VehicleResponse` |
| `delete(Long id)` | vehicle ID | `void` |

**Dependencies:** None (pure interface)  
**SOLID:** DIP — `VehicleController` depends on this interface only.

---

### `VehicleServiceImpl.java` — `@Service @Transactional`

**What it does:** Implements `VehicleService`. Enforces business rules: vehicle number uniqueness, existence checks, normalisation, and mapping.

**Dependencies injected:**
- `VehicleRepository` — JPA persistence
- `VehicleNumberNormalizer` — normalises vehicle number before save/check
- `VehicleMapper` — converts between DTOs and entities

**Business rules:**
- **create:** normalise number → check `existsByVehicleNumber` → throw `DuplicateVehicleNumberException` if taken → `toEntity(request, normalizedNumber)` → save → `toResponse`
- **list (`@Transactional(readOnly = true)`):** `findAll()` → map each to `VehicleResponse`
- **getById (`@Transactional(readOnly = true)`):** `findById` → throw `VehicleNotFoundException` if missing → `toResponse`
- **update:** find entity (or throw `VehicleNotFoundException`) → normalise new number → check `existsByVehicleNumberAndIdNot` → throw `DuplicateVehicleNumberException` if taken → `updateEntity(vehicle, request, normalizedNumber)` → save → `toResponse`
- **delete:** check `existsById` (or throw `VehicleNotFoundException`) → `deleteById`

**Throws:** `VehicleNotFoundException` (404), `DuplicateVehicleNumberException` (409)  
**SOLID:** SRP — orchestrates rules only; normalisation and mapping are delegated.  
**Test file:** `VehicleServiceImplTest.java` (10 tests)

---

### `VehicleNumberNormalizer.java` — Interface

**What it does:** Defines the contract for normalising raw vehicle number strings.  
**Method:** `String normalize(String vehicleNumber)`  
**SOLID:** OCP — alternative normalisation strategies (e.g., regex stripping) can be plugged in without touching `VehicleServiceImpl`.

---

### `DefaultVehicleNumberNormalizer.java` — `@Component`

**What it does:** Implements `VehicleNumberNormalizer`. Strips whitespace and uppercases the input.

**Logic:**
- Returns `null` if input is `null`
- Returns `vehicleNumber.trim().toUpperCase()` otherwise

**Input:** Raw string (e.g., `" abc-123 "`)  
**Output:** Normalised string (e.g., `"ABC-123"`) or `null`  
**SOLID:** SRP — single normalisation responsibility.  
**Test file:** `DefaultVehicleNumberNormalizerTest.java` (3 tests)

---

### `VehicleMapper.java` — Interface

**What it does:** Defines conversion between `VehicleRequest`, `Vehicle` (entity), and `VehicleResponse` (record).  
**Methods:**
- `Vehicle toEntity(VehicleRequest request, String normalizedVehicleNumber)` — creates a new entity from a request DTO + pre-normalised vehicle number
- `void updateEntity(Vehicle vehicle, VehicleRequest request, String normalizedVehicleNumber)` — mutates an existing entity in-place
- `VehicleResponse toResponse(Vehicle vehicle)` — converts entity to the immutable response record

**SOLID:** OCP — custom mapping logic (e.g., MapStruct) can replace the default without touching service or controller.

---

### `DefaultVehicleMapper.java` — `@Component`

**What it does:** Implements `VehicleMapper` with hand-written field-by-field mapping.

**`toEntity` sets:** `vehicleNumber` (from `normalizedVehicleNumber`), `company`, `type`, `brand`, `model`, `status`  
**`updateEntity` mutates:** same six fields on the existing `Vehicle`  
**`toResponse` maps to record:** `id()`, `vehicleNumber()`, `company()`, `type()`, `brand()`, `model()`, `status()`

> **Note:** `VehicleResponse` is a Java `record` — use record accessor methods (`id()`, not `getId()`).

**SOLID:** SRP — only mapping logic, no persistence or business rules.  
**Test file:** `DefaultVehicleMapperTest.java` (3 tests)

---

## Health Cluster

### `HealthCheck.java` — Interface

**What it does:** Defines a single health probe contract.  
**Methods:**
- `String name()` — human-readable probe name (e.g., `"database"`)
- `boolean isHealthy()` — returns `true` if the probe passes

**SOLID:** OCP — add any new probe (Redis, disk, external API) by implementing this interface and annotating with `@Component`. No existing code changes needed.

---

### `DatabaseHealthCheck.java` — `@Component`

**What it does:** Implements `HealthCheck` for the relational database.

**Probe logic:** Runs `"SELECT 1"` via `JdbcTemplate.queryForObject`. Returns `true` on success, `false` if any exception is thrown.

**Dependencies injected:** `JdbcTemplate`  
**`name()`:** returns `"database"`  
**SOLID:** SRP — only database probe responsibility.  
**Test file:** `DatabaseHealthCheckTest.java` (3 tests)

---

### `HealthService.java` — Interface

**What it does:** Defines the aggregate health check contract.  
**Method:** `HealthReport check()`

**Inner record (defined here):**
```java
record HealthReport(boolean healthy, Map<String, String> details) {}
```
- `healthy` — `true` only if **all** probes pass
- `details` — ordered map: first entry is `"status"` → `"UP"` / `"DOWN"`, then one entry per probe

**SOLID:** DIP — `HealthController` depends on this interface; it never touches individual `HealthCheck` beans.

---

### `HealthServiceImpl.java` — `@Service`

**What it does:** Implements `HealthService`. Collects all `HealthCheck` beans and aggregates their results.

**Dependencies injected:** `List<HealthCheck>` — Spring auto-collects all `@Component` beans implementing `HealthCheck`.

**Aggregation logic:**
1. Iterates the list; calls `isHealthy()` on each probe
2. `healthy = true` iff all probes return `true`
3. Builds a `LinkedHashMap` — inserts `"status"` → `"UP"/"DOWN"` first, then each `probe.name()` → `"UP"/"DOWN"`
4. Returns `new HealthReport(allHealthy, Map.copyOf(body))` (unmodifiable map)

**SOLID:** OCP — adding a new `HealthCheck` bean automatically appears in the report with zero changes here.  
**Test file:** `HealthServiceImplTest.java` (2 tests)

---

## Test Coverage Summary

| Test File | Tests | What is Covered |
|---|---|---|
| `AuthServiceImplTest.java` | 4 | Successful login, bad username, bad password, token delegation |
| `JwtTokenServiceTest.java` | 4 | Token non-null, `Bearer` type, expiry seconds, `sub` claim |
| `VehicleServiceImplTest.java` | 10 | All CRUD paths + duplicate/not-found edge cases |
| `DefaultVehicleMapperTest.java` | 3 | `toEntity`, `updateEntity`, `toResponse` |
| `DefaultVehicleNumberNormalizerTest.java` | 3 | Null input, whitespace trimming, uppercase |
| `DatabaseHealthCheckTest.java` | 3 | Healthy query, exception → unhealthy, name check |
| `HealthServiceImplTest.java` | 2 | All healthy report, partial failure report |

---

## Key Patterns & Notes for Future Sessions

- **All service classes depend on interfaces, not concrete types** — the Spring IoC container wires implementations automatically.
- **`VehicleServiceImpl` is `@Transactional`** — all public methods participate in a transaction by default (`list()` and `getById()` override with `@Transactional(readOnly = true)`). If a `DuplicateVehicleNumberException` or `VehicleNotFoundException` is thrown, any in-progress database work rolls back.
- **`JwtTokenService` reads `app.jwt.expiration-minutes`** — this property must exist in `application.properties` (or be set via `@TestPropertySource` in tests).
- **`HealthServiceImpl` uses `List<HealthCheck>` injection** — this is a Spring feature: when a list of an interface type is injected, Spring provides all beans implementing that interface. Order follows bean declaration order unless `@Order` is used.
- **`VehicleResponse` is a record** — accessor methods are `id()`, `vehicleNumber()`, `company()`, `type()`, `brand()`, `model()`, `status()` (no `get` prefix). Tests must use record accessors.
- **`package-info.java`** is also present in `service/` (package declaration only).

