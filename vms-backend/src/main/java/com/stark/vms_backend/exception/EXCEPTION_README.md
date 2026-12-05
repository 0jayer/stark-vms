# Exception Package — README

**Package:** `com.stark.vms_backend.exception`  
**Path:** `src/main/java/com/stark/vms_backend/exception/`  
**Purpose:** Centralised, typed exception hierarchy. All domain errors extend a single base class so the global handler needs only one `@ExceptionHandler` method.

---

## Class Hierarchy

```
RuntimeException
└── ApiException  (abstract)
    ├── InvalidCredentialsException       → HTTP 401
    ├── InvalidCurrentPasswordException   → HTTP 400
    ├── InvalidResetTokenException        → HTTP 400
    ├── InvalidFileUploadException        → HTTP 400
    ├── VehicleNotFoundException          → HTTP 404
    ├── DriverNotFoundException           → HTTP 404
    ├── MaintenanceRecordNotFoundException → HTTP 404
    ├── VehicleDocumentNotFoundException  → HTTP 404
    ├── DuplicateVehicleNumberException   → HTTP 409
    ├── DuplicateLicenseNumberException   → HTTP 409
    ├── DuplicateUsernameException        → HTTP 409
    └── DuplicateEmailException           → HTTP 409
```

`GlobalExceptionHandler` catches `ApiException` (covers all three subclasses) plus `DataIntegrityViolationException` from Spring Data.

---

## Files

```
exception/
├── ApiException.java                     — Abstract base (HttpStatus + message)
├── InvalidCredentialsException.java      — 401 Unauthorized
├── VehicleNotFoundException.java         — 404 Not Found
├── DuplicateVehicleNumberException.java  — 409 Conflict
├── GlobalExceptionHandler.java           — @RestControllerAdvice translating exceptions to ErrorResponse
└── package-info.java                     — Package declaration only
```

### `ApiException.java` — Abstract Base Class

**What it does:** Base for all domain exceptions. Carries an `HttpStatus` so the handler never needs `instanceof` checks or switch-cases.

**Fields:**
- `HttpStatus status` — the HTTP response code this error maps to

**Constructor:** `protected ApiException(HttpStatus status, String message)`

**Method:** `HttpStatus getStatus()` — returns the stored status

**SOLID:**
- **SRP** — only carries status + message metadata; no HTTP writing logic.
- **OCP** — adding a new domain error means creating a new subclass; `GlobalExceptionHandler` does not change.
- **DIP** — the handler depends on `ApiException`, not on concrete subtypes.

**Test coverage:** Tested indirectly through subclass tests in `GlobalExceptionHandlerTest.java`.

---

### `InvalidCredentialsException.java`

**What it does:** Thrown by `AuthServiceImpl` when username is not found or password does not match.

**Extends:** `ApiException`  
**HTTP Status:** `HttpStatus.UNAUTHORIZED` (401)  
**Default message:** `"Invalid username or password"`  
**Constructor:** `InvalidCredentialsException()` — calls `super(HttpStatus.UNAUTHORIZED, "Invalid username or password")`

**Thrown by:** `AuthServiceImpl.login()`  
**Caught by:** `GlobalExceptionHandler.handleApiException(ApiException)`

---

### `VehicleNotFoundException.java`

**What it does:** Thrown by `VehicleServiceImpl` when a vehicle ID does not exist in the database.

**Extends:** `ApiException`  
**HTTP Status:** `HttpStatus.NOT_FOUND` (404)  
**Message:** `"Vehicle with ID " + id + " not found"`  
**Constructor:** `VehicleNotFoundException(Long id)`

**Thrown by:** `VehicleServiceImpl.getById()`, `update()`, `delete()`  
**Caught by:** `GlobalExceptionHandler.handleApiException(ApiException)`

---

### `DuplicateVehicleNumberException.java`

**What it does:** Thrown by `VehicleServiceImpl` when a vehicle number already exists (on create or update).

**Extends:** `ApiException`  
**HTTP Status:** `HttpStatus.CONFLICT` (409)  
**Message:** `"Vehicle with number '" + vehicleNumber + "' already exists"`  
**Constructor:** `DuplicateVehicleNumberException(String vehicleNumber)`

**Thrown by:** `VehicleServiceImpl.create()`, `update()`  
**Caught by:** `GlobalExceptionHandler.handleApiException(ApiException)`

> **Note:** `VehicleController` also has a local `@ExceptionHandler(DataIntegrityViolationException.class)` which returns a vehicle-specific 409 message as a last-resort safety net (in case a DB constraint fires before the service check).

---

### `GlobalExceptionHandler.java` — `@RestControllerAdvice`

**What it does:** Intercepts exceptions thrown from any `@RestController` and converts them to structured JSON `ErrorResponse` objects.

**Handlers:**

| Method | Catches | HTTP Status | Message / Body |
|---|---|---|---|
| `handleApiException(ApiException)` | All `ApiException` subclasses | `ex.getStatus()` | `ex.getMessage()` |
| `handleDataIntegrityViolation(DataIntegrityViolationException)` | Spring Data constraint violations | `409 CONFLICT` | `"A resource with this unique identifier already exists"` |
| `handleValidationErrors(MethodArgumentNotValidException)` | `@Valid` body validation failures | `400 BAD_REQUEST` | `"Validation failed for one or more fields"` + `fieldErrors` map |
| `handleHttpMessageNotReadable(HttpMessageNotReadableException)` | Malformed JSON / invalid enum | `400 BAD_REQUEST` | `"Malformed JSON request or invalid field value"` |
| `handleMethodArgumentTypeMismatch(MethodArgumentTypeMismatchException)` | Bad path/query param type | `400 BAD_REQUEST` | `"Invalid parameter: " + ex.getName()` |
| `handleGenericException(Exception)` | Fallback for any other exception | `500 INTERNAL_SERVER_ERROR` | `"An unexpected internal server error occurred"` |

**Output type:** `ResponseEntity<ErrorResponse>`

**Helpers:** `buildResponse(HttpStatus status, String message)` and `buildResponse(HttpStatus status, String message, Map<String, String> fieldErrors)` — delegate to `ErrorResponse.of(...)` wrapped in `ResponseEntity`.

**Dependencies:**
- `ErrorResponse` — the DTO used for all error JSON
- `ApiException` hierarchy — the domain errors
- Spring's `DataIntegrityViolationException` — DB-level constraint catches

**SOLID:**
- **SRP** — only translates exceptions to HTTP responses.
- **OCP** — new domain exceptions require no changes here because they all extend `ApiException`.
- **DIP** — depends on the abstract `ApiException`, not concrete subclasses.

**Test file:** `GlobalExceptionHandlerTest.java` (4 tests)

---

## Error JSON Shape

All error responses use `ErrorResponse`:

```json
{
  "timestamp": "2025-01-01T00:00:00Z",
  "status": 404,
  "error": "Not Found",
  "message": "Vehicle with ID 42 not found"
}
```

---

## Key Patterns & Notes for Future Sessions

- **Never add `instanceof` or `switch` in `GlobalExceptionHandler`** — extend `ApiException` instead.
- **`DataIntegrityViolationException` is Spring's DB-layer exception** (from `spring-data-jpa`). It fires when a SQL constraint (UNIQUE, NOT NULL, FK) is violated. It is caught as a generic fallback; the service layer should throw the more-specific `DuplicateVehicleNumberException` before the DB ever sees the duplicate.
- **`@RestControllerAdvice`** = `@ControllerAdvice` + `@ResponseBody`. It applies globally across all controllers.
- **In `@WebMvcTest` controller tests**, import `GlobalExceptionHandler.class` via `@Import(...)` so exception-to-JSON conversion works in the test slice.

