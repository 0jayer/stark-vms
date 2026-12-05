# Entity Package — README

**Package:** `com.stark.vms_backend.entity`  
**Path:** `src/main/java/com/stark/vms_backend/entity/`  
**Purpose:** JPA-managed domain objects that map directly to database tables. These are the **internal** data model — they are never serialised directly to the API (the DTO layer handles that).

---

## Files

```
entity/
├── AppUser.java              — JPA entity for app_users table
├── DocumentExpiryStatus.java — Enum: EXPIRED, EXPIRING_SOON, VALID
├── DocumentType.java         — Enum: REGISTRATION, TAX_TOKEN, INSURANCE, FITNESS_CERTIFICATE, OTHER
├── Driver.java               — JPA entity for drivers table
├── MaintenanceRecord.java    — JPA entity for maintenance_records table
├── PasswordResetToken.java   — JPA entity for password_reset_tokens table
├── Vehicle.java              — JPA entity for vehicles table (optional ManyToOne Driver)
├── VehicleDocument.java      — JPA entity for vehicle_documents table (byte[] LOB + expiryDate)
├── VehicleStatus.java        — Enum: ACTIVE, MAINTENANCE, INACTIVE
└── package-info.java         — Package declaration only
```

### `AppUser.java` — JPA Entity

**Table name:** `app_users`

**What it does:** Represents an authenticated user of the system. Currently only used for login; there is no user management API.

**Fields & Column mappings:**

| Field | Column | Type | Constraints |
|---|---|---|---|
| `id` | `id` (PK) | `Long` | `@GeneratedValue(IDENTITY)` — auto-increment |
| `username` | `username` | `VARCHAR(50)` | `NOT NULL`, `UNIQUE` |
| `passwordHash` | `password_hash` | `VARCHAR(100)` | `NOT NULL` |

**Constructors:**
- `protected AppUser()` — no-arg constructor required by JPA (Hibernate instantiates entities via reflection)
- `AppUser(String username, String passwordHash)` — public constructor for creation (e.g., `AdminSeeder`)

**Accessors:** `getId()`, `getUsername()`, `getPasswordHash()` — read-only (no setters), making the entity effectively immutable after construction.

**Used by:**
- `AppUserRepository.findByUsername()` — login lookup in `AuthServiceImpl`
- `AdminSeeder` — seeds the initial admin user on startup
- `JwtTokenService` — reads `getUsername()` to populate the JWT `sub` claim

**SOLID:** SRP — only represents persistence state; no business logic.

---

### `Vehicle.java` — JPA Entity

**Table name:** `vehicles`

**What it does:** Represents a vehicle managed by the VMS. The unique constraint on `vehicle_number` is enforced at both the application level (by `VehicleServiceImpl`) and the database level.

**Fields & Column mappings:**

| Field | Column | Type | Constraints |
|---|---|---|---|
| `id` | `id` (PK) | `Long` | `@GeneratedValue(IDENTITY)` |
| `vehicleNumber` | `vehicle_number` | `VARCHAR(50)` | `NOT NULL`, `UNIQUE` (also via `@UniqueConstraint`) |
| `company` | `company` | `VARCHAR(100)` | `NOT NULL` |
| `type` | `type` | `VARCHAR(50)` | `NOT NULL` |
| `brand` | `brand` | `VARCHAR(50)` | `NOT NULL` |
| `model` | `model` | `VARCHAR(50)` | `NOT NULL` |
| `status` | `status` | `VARCHAR(20)` | `NOT NULL`, stored as enum name string |

**Table-level constraint:**
```java
@UniqueConstraint(name = "uk_vehicles_vehicle_number", columnNames = "vehicle_number")
```
This named constraint fires `DataIntegrityViolationException` at the DB level if the application-level uniqueness check is bypassed.

**Status storage:** `@Enumerated(EnumType.STRING)` — stores `"ACTIVE"`, `"MAINTENANCE"`, or `"INACTIVE"` as strings in the column (not numeric ordinals). This makes the DB human-readable and safe to reorder enum constants.

**Constructors:**
- `Vehicle()` — no-arg for JPA
- `Vehicle(String vehicleNumber, String company, String type, String brand, String model, VehicleStatus status)` — without ID (use for new entities)
- `Vehicle(Long id, String vehicleNumber, ...)` — with ID (use in tests when you need a fully-populated entity)

**Accessors:** Full getters and setters for all fields (mutable entity — updated in-place by `VehicleServiceImpl.update()` via `DefaultVehicleMapper.updateEntity()`).

**Used by:**
- `VehicleRepository` — persistence
- `DefaultVehicleMapper` — `toEntity()`, `updateEntity()`, `toResponse()`
- `VehicleServiceImpl` — CRUD orchestration

**SOLID:** SRP — only persistence state; no business rules.

> **Note:** `Vehicle` fields (`vehicleNumber`, `company`, `type`, `brand`, `model`, `status`) map 1:1 to
> `VehicleRequest` and `VehicleResponse` (with `id` on `Vehicle` and `VehicleResponse`). `DefaultVehicleMapper`
> handles the entity ↔ DTO conversion so services/controllers stay decoupled from entity construction.

---

### `VehicleStatus.java` — Enum

**What it does:** Defines the allowed lifecycle states of a vehicle.

**Values:**

| Constant | Meaning |
|---|---|
| `ACTIVE` | Vehicle is in active service |
| `MAINTENANCE` | Vehicle is undergoing maintenance |
| `INACTIVE` | Vehicle is not in service |

**Used by:**
- `Vehicle.status` field (stored as `EnumType.STRING` in DB)
- `VehicleRequest.status` field (inbound API value — Jackson deserialises the JSON string to this enum)
- `VehicleResponse.status()` record component (outbound API value — Jackson serialises back to string)

**SOLID:** OCP — adding a new state (e.g., `RETIRED`) only requires adding a constant here and optionally updating business logic; no existing code breaks.

---

## Relationship Overview

```
AppUser          (table: app_users)
  └── used by AuthServiceImpl for login

Vehicle          (table: vehicles)
  ├── vehicleNumber — unique, normalised to uppercase by DefaultVehicleNumberNormalizer
  └── status        — VehicleStatus enum (ACTIVE / MAINTENANCE / INACTIVE)
```

There is **no JPA relationship** (`@ManyToOne`, `@OneToMany`) between `AppUser` and `Vehicle` in the current schema; they are independent tables.

---

## Key Patterns & Notes for Future Sessions

- **JPA requires a no-arg constructor** — always keep `public Vehicle()` and `protected AppUser()`. Do not delete them even if the IDE flags them as unused.
- **`EnumType.STRING` vs `EnumType.ORDINAL`** — the codebase uses `STRING`. Never switch to `ORDINAL`; if you reorder enum constants, the stored integer values would break.
- **`AppUser` has no setters** — it is intentionally immutable. If you need to change a user's password, delete and re-create the user (or add an explicit method).
- **`Vehicle` is mutable** — `DefaultVehicleMapper.updateEntity()` calls setters directly to avoid creating a new entity and losing Hibernate's change tracking.
- **The unique constraint exists at two levels** — service layer (throws `DuplicateVehicleNumberException`) and DB (`uk_vehicles_vehicle_number`). The DB constraint is a safety net; the service check should always fire first.

