# `config/` Package — VMS Backend

> **Purpose for new sessions:** This document fully describes every file in
> `vms-backend/src/main/java/com/stark/vms_backend/config/`.
> Read this before touching security, JWT, CORS, or admin-seeding code.

## Overview

The `config` package contains **Spring configuration beans only**.
No business logic lives here. The package was refactored to follow **SRP** and **OCP**:
each class has exactly one configuration concern, and they depend on abstractions
rather than on each other's internals.

```
config/
├── AdminSeeder.java               — Seeds the initial admin user at startup
├── CorsConfig.java                — Global CORS policy for /api/**
├── JwtCryptoConfig.java           — Crypto beans: SecretKey, PasswordEncoder, JwtEncoder, JwtDecoder
├── JsonAuthenticationEntryPoint.java — Writes JSON 401 responses for unauthenticated requests
└── SecurityConfig.java            — HTTP route authorization + wires the security filter chain
```

---

## 1. `AdminSeeder.java`

**File:** `config/AdminSeeder.java`

### What it does
Annotated with `@Component` and implements Spring Boot's `ApplicationRunner`. Runs **once at application startup**,
after the full Spring context is ready. Checks `users.findByUsername(username).isEmpty()`; if absent, it
BCrypt-encodes the password and saves `new AppUser(username, passwordEncoder.encode(password))`.
The password is **never logged or exposed**.

### Inputs (from `application.properties` / environment variables)
| Property | Env variable | Description |
|---|---|---|
| `app.admin.username` | `ADMIN_USERNAME` | Username for the first admin account |
| `app.admin.password` | `ADMIN_PASSWORD` | Plain-text password (BCrypt-hashed before saving) |

### Outputs
- If admin does not exist: one new row in the `app_users` table.
- If admin already exists: no-op.

### Dependencies (injected)
| Dependency | Interface | Purpose |
|---|---|---|
| `AppUserRepository` | `JpaRepository<AppUser, Long>` | Lookup and save user |
| `PasswordEncoder` | Spring Security | BCrypt-encode the plain-text password |

### SOLID notes
- **SRP ✅** — single responsibility: seed the admin user.
- **OCP ✅** — no modification needed to seed additional roles; extend with a new `ApplicationRunner` bean.

### Test coverage
`config/AdminSeederTest.java` — 2 unit tests: (1) admin absent → encodes and saves; (2) admin present → skips.

---

## 2. `CorsConfig.java`

**File:** `config/CorsConfig.java`

### What it does
Implements `WebMvcConfigurer` to register global CORS rules for all `/api/**` routes.
Origins are read from a comma-separated property (trimmed, empty entries filtered out) and passed to
`allowedOriginPatterns(...)` (not `allowedOrigins`), which enables port wildcards such as `http://localhost:*`
for Flutter web running on any local port.

### Inputs (from `application.properties` / environment variables)
| Property | Env variable | Default | Description |
|---|---|---|---|
| `app.cors.allowed-origins` | `APP_CORS_ALLOWED_ORIGINS` | `http://localhost:*,http://127.0.0.1:*` | Comma-separated origin patterns |

### Allowed configuration
| Setting | Value |
|---|---|
| Path pattern | `/api/**` |
| Methods | `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS` |
| Headers | `Content-Type`, `Authorization` |
| Exposed headers | `Content-Disposition` |
| Credentials | `false` (cookies not sent cross-origin) |

### SOLID notes
- **SRP ✅** — single responsibility: CORS policy.
- **OCP ✅** — origins are config-driven; no code changes for new environments.

### Test coverage
`config/CorsConfigTest.java` — 3 integration tests via `@SpringBootTest`.

---

## 3. `JwtCryptoConfig.java`

**File:** `config/JwtCryptoConfig.java`

### What it does
Provides **three Spring beans** required for JWT and password security:

| Bean | Type | Description |
|---|---|---|
| `passwordEncoder()` | `PasswordEncoder` | BCrypt encoder/verifier for user passwords |
| `jwtEncoder()` | `JwtEncoder` | Signs JWTs using `HmacSHA256` + the shared secret |
| `jwtDecoder()` | `JwtDecoder` | Verifies incoming JWT signatures using the same secret |

The raw secret string is converted to UTF-8 bytes and wrapped in `SecretKeySpec(bytes, "HmacSHA256")`
in the constructor. An `IllegalStateException("JWT_SECRET must be at least 32 characters")` is thrown at
startup if `bytes.length < 32`. `jwtEncoder()` uses `NimbusJwtEncoder` with `ImmutableSecret`, and
`jwtDecoder()` uses `NimbusJwtDecoder.withSecretKey(secretKey).macAlgorithm(MacAlgorithm.HS256)`.

> **Note:** `app.jwt.expiration-minutes=60` in `application.properties` is consumed by `JwtTokenService`
> (in `service/`), not by `JwtCryptoConfig`.

### Inputs (from `application.properties` / environment variables)
| Property | Env variable | Constraint |
|---|---|---|
| `app.jwt.secret` | `JWT_SECRET` | **Must be ≥ 32 characters**; never commit to source control |

### Outputs (registered Spring beans)
- `PasswordEncoder` — used by `AdminSeeder` and `AuthServiceImpl`
- `JwtEncoder` — used by `JwtTokenService` to sign tokens on login
- `JwtDecoder` — used by Spring Security's OAuth2 resource server to verify every incoming request

### SOLID notes
- **SRP ✅** — sole responsibility: cryptographic wiring. No HTTP routes, no business logic.
- Extracted from the original monolithic `SecurityConfig` during the SOLID refactor.

### Test coverage
`config/JwtCryptoConfigTest.java` — 2 tests: short secret throws, valid secret creates all three beans.

---

## 4. `JsonAuthenticationEntryPoint.java`

**File:** `config/JsonAuthenticationEntryPoint.java`

### What it does
Implements Spring Security's `AuthenticationEntryPoint`. Called automatically by the
Spring Security filter chain whenever an unauthenticated or badly-authenticated request
reaches a protected endpoint (`/api/vehicles/**`).

Writes a **JSON 401 Unauthorized** body directly to `response.getOutputStream()` using
`ErrorResponse.of(HttpStatus.UNAUTHORIZED, "Authentication is required or the token is invalid")`
and `tools.jackson.databind.ObjectMapper` (Jackson 3 / Spring Boot 4 package).

### Input
An `AuthenticationException` from Spring Security (e.g. missing token, expired token, bad signature).

### Output — HTTP response written directly
```json
{
  "timestamp": "2026-11-29T...",
  "status": 401,
  "error": "Unauthorized",
  "message": "Authentication is required or the token is invalid"
}
```

### Dependencies (injected)
| Dependency | Purpose |
|---|---|
| `ObjectMapper` | Serialise `ErrorResponse` to JSON |

### SOLID notes
- **SRP ✅** — single responsibility: write the 401 JSON response.
- **DIP ✅** — `SecurityConfig` depends on the `AuthenticationEntryPoint` *interface*, not this class directly.
- Extracted from an inline lambda in the original `SecurityConfig` during the SOLID refactor.

### Test coverage
`config/JsonAuthenticationEntryPointTest.java` — 1 test: verifies status 401, `Content-Type: application/json`, and all fields in the response body.

---

## 5. `SecurityConfig.java`

**File:** `config/SecurityConfig.java`

### What it does
Defines the `SecurityFilterChain` bean — the **single source of truth for HTTP route
authorization rules**. All crypto and error-response concerns are delegated to
`JwtCryptoConfig` and `JsonAuthenticationEntryPoint` (imported via `@Import`).

### Route authorization table
| Route | Auth required | Notes |
|---|---|---|
| `POST /api/auth/login` | ❌ Public | Login endpoint |
| `POST /api/auth/signup` | ❌ Public | Sign-up endpoint |
| `POST /api/auth/forgot-password` | ❌ Public | Request 6-digit reset code |
| `POST /api/auth/reset-password` | ❌ Public | Reset password with 6-digit code |
| `GET /api/health` | ❌ Public | Health check |
| `OPTIONS /**` | ❌ Public | CORS preflight |
| `/api/vehicles/**` | ✅ JWT Bearer | All vehicle CRUD + search/pagination + driver assignment + nested maintenance/documents |
| `/api/drivers/**` | ✅ JWT Bearer | All driver CRUD |
| `/api/maintenance/**` | ✅ JWT Bearer | Maintenance record update/delete |
| `/api/documents/**` | ✅ JWT Bearer | Vehicle document download/delete |
| `/api/dashboard/**` | ✅ JWT Bearer | Aggregated dashboard summary |
| `/api/account/**` | ✅ JWT Bearer | Current user account info & password change |
| Any other | ❌ Denied | `denyAll()` |

### Security settings
| Setting | Value |
|---|---|
| CSRF | Disabled (stateless JWT API) |
| Sessions | `STATELESS` — no server-side session |
| Token format | JWT (OAuth2 Resource Server, HS256) |
| 401 handler | `JsonAuthenticationEntryPoint` |

### Dependencies (injected via `@Import` or parameter)
| Dependency | Source |
|---|---|
| `JwtDecoder` | `JwtCryptoConfig` |
| `AuthenticationEntryPoint` | `JsonAuthenticationEntryPoint` |

### SOLID notes
- **SRP ✅** — sole responsibility: route authorization rules.
- **DIP ✅** — injects `AuthenticationEntryPoint` by interface; swapping implementations requires no change here.

### Key context for new sessions
- `.cors(Customizer.withDefaults())` automatically picks up `CorsConfig`'s `WebMvcConfigurer` rules.
- `@Import({JwtCryptoConfig.class, JsonAuthenticationEntryPoint.class})` ensures those beans
  are always available when `SecurityConfig` is loaded (important for `@WebMvcTest` slices
  which do not load the full context).
- Tests that import `SecurityConfig` **must** add:
  ```java
  @TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
  ```
  or the `< 32` byte validation in `JwtCryptoConfig` throws `IllegalStateException` at test startup.

---

## Environment variables summary

| Variable | Used by | Required | Notes |
|---|---|---|---|
| `JWT_SECRET` | `JwtCryptoConfig` | ✅ | ≥ 32 chars; HS256 signing key |
| `ADMIN_USERNAME` | `AdminSeeder` | ✅ | First admin login name |
| `ADMIN_PASSWORD` | `AdminSeeder` | ✅ | Plain text; BCrypt-hashed before DB insert |
| `DB_URL` | `application.properties` | ✅ | JDBC URL |
| `DB_USERNAME` | `application.properties` | ✅ | DB user |
| `DB_PASSWORD` | `application.properties` | ✅ | DB password |
| `APP_CORS_ALLOWED_ORIGINS` | `CorsConfig` | ❌ | Defaults to `http://localhost:*,http://127.0.0.1:*` |

