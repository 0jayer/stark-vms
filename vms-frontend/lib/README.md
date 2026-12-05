# VMS Frontend (`vms-frontend/lib`) — Architecture & Source Index

This Flutter web/desktop frontend follows **MVVM + Layered Architecture** using `ChangeNotifier`, `ListenableBuilder`, `go_router`, and explicit constructor dependency injection via `AppDependencies` (no global singletons).

**Entry point:** `lib/main.dart` (`main()` -> `AppDependencies` -> `authSession.load()` -> `VmsApp` -> `createRouter(dependencies)`).

---

## Folder Structure

```text
lib/
├── main.dart                     # App entrypoint & VmsApp root widget
├── app/                          # App-wide wiring, routing, config, theme
├── data/                         # Data layer (no UI state / ChangeNotifier)
│   ├── models/                   # Domain/API models & enums
│   ├── repositories/             # Stateless CRUD repositories
│   └── services/                 # HTTP client, exceptions, auth & token storage
└── ui/                           # Presentation layer
    ├── core/widgets/             # Shared reusable UI components
    └── features/                 # Feature-first MVVM modules
        ├── account/              # Account profile & password change
        ├── auth/                 # Login, signup, forgot-password (views + view_models)
        ├── dashboard/            # Fleet overview, KPIs & alerts (views + view_models)
        ├── drivers/              # Driver list & create/edit form (views + view_models)
        ├── shell/                # Authenticated desktop shell layout
        └── vehicles/             # Vehicle list, detail (maintenance & docs), & create/edit form
```

---

## Folder-by-Folder Reference

### 1. `lib/app/` — Application Wiring & Configuration
| File | Key Symbols | Purpose |
|---|---|---|
| `config.dart` | `AppConfig` | Compile-time config via `--dart-define=API_BASE_URL=...` (defaults to `http://localhost:8080`, `10s` timeout). |
| `dependencies.dart` | `AppDependencies` | Composition root instantiating `AppConfig`, `AuthSession`, `ApiClient`, `AuthService`, all repositories (`VehicleRepository`, `DriverRepository`, `MaintenanceRepository`, `VehicleDocumentRepository`, `DashboardRepository`, `AccountRepository`), and ViewModel factories. |
| `router.dart` | `createRouter(AppDependencies)` | `GoRouter` with `refreshListenable: dependencies.authSession`, auth redirect guard (`/login`, `/signup`, `/forgot-password` <-> `/dashboard`), and `ShellRoute` wrapping `/dashboard`, `/vehicles`, `/vehicles/new`, `/vehicles/edit/:id`, `/vehicles/:id`, `/drivers`, `/drivers/new`, `/drivers/edit/:id`, `/account`. |
| `theme.dart` | `AppTheme` | Material 3 light theme and Stark Group palette (`deepBlue`, `corporateBlue`, `successGreen` for active/success only, `errorRed` for delete/errors only). |

### 2. `lib/data/` — Data Layer

#### `lib/data/models/`
| File | Key Symbols | Purpose |
|---|---|---|
| `dashboard_summary.dart` | `DashboardSummary` | Aggregated fleet/driver/document/maintenance counts, total cost, `urgentDocuments`, and `recentMaintenance`. |
| `driver.dart` | `Driver` | Driver model (`id`, `name`, `phone`, `licenseNumber`, `licenseExpiry`, `notes`) with `fromJson`, `toJson`, `copyWith`. |
| `maintenance_record.dart` | `MaintenanceRecord` | Vehicle maintenance log (`id`, `vehicleId`, `vehicleNumber`, `serviceDate`, `maintenanceType`, `cost`, `workshop`, `notes`). |
| `paged_response.dart` | `PagedResponse<T>` | Generic paginated wrapper (`content`, `page`, `size`, `totalElements`, `totalPages`, `first`, `last`). |
| `user_account.dart` | `UserAccount` | Immutable account profile model (`id`, `username`, `email`) with `fromJson`. |
| `vehicle.dart` | `Vehicle`, `VehicleStatus` | `Vehicle` immutable model (`id`, `vehicleNumber`, `company`, `type`, `brand`, `model`, `status`, optional `driverId`/`driverName`) with `fromJson`, `toJson`, `copyWith`. |
| `vehicle_document.dart` | `VehicleDocument`, `DocumentType`, `DocumentExpiryStatus` | Document metadata model + category & expiry status enums (`EXPIRED`, `EXPIRING_SOON`, `VALID`). |

#### `lib/data/repositories/`
| File | Key Symbols | Purpose |
|---|---|---|
| `account_repository.dart` | `AccountRepository` | Stateless repository wrapping `ApiClient` (`getAccount()` via `GET /api/account`, `changePassword(...)` via `PUT /api/account/password`). |
| `dashboard_repository.dart` | `DashboardRepository` | Fetches aggregated fleet summary via `GET /api/dashboard/summary`. |
| `driver_repository.dart` | `DriverRepository` | Stateless CRUD repository for `/api/drivers` (`getDrivers`, `getDriver`, `createDriver`, `updateDriver`, `deleteDriver`). |
| `maintenance_repository.dart` | `MaintenanceRepository` | Maintenance CRUD for `/api/vehicles/{id}/maintenance` and `/api/maintenance/{id}`. |
| `vehicle_document_repository.dart` | `VehicleDocumentRepository` | Document listing, multipart upload, byte download (`/api/documents/{id}/download`), and delete. |
| `vehicle_repository.dart` | `VehicleRepository` | Vehicle CRUD, paginated/filtered search (`getVehiclesPage`), and driver assignment (`assignDriver`). Holds **no** UI state. |

#### `lib/data/services/`
| File | Key Symbols | Purpose |
|---|---|---|
| `api_client.dart` | `ApiClient` | `http.Client` wrapper with base URL, timeout, JSON encode/decode, Bearer token injection via optional `TokenProvider`, and automatic `tokenProvider?.clear()` on `401` for non-`/api/auth/` paths. Throws `ApiException`. |
| `api_exception.dart` | `ApiException` | Typed exception parsing Spring Boot error JSON (`{timestamp, status, error, message, fieldErrors?}`), exposing `fieldErrorStrings`, plus `.unreachable()` and `.timeout()` factories. |
| `auth_session.dart` | `AuthSession`, `AuthStateListenable`, `TokenProvider`, `SessionStore` | `ChangeNotifier` persisting JWT token & expiry in per-tab `KeyValueStorage` (`window.sessionStorage` on Web so page refresh keeps you signed in, closing the tab logs you out). |
| `session_storage.dart` | `KeyValueStorage`, `createDefaultSessionStorage` | Platform-conditional storage interface backed by `session_storage_web.dart` (`window.sessionStorage`) on Web and `session_storage_io.dart` (`InMemoryKeyValueStorage`) on non-Web/tests. |
| `auth_service.dart` | `AuthService` | Calls `/api/auth/login` (persisting JWT via `SessionStore`), `/api/auth/signup` (without auto-login), `/api/auth/forgot-password`, and `/api/auth/reset-password` via `ApiClient`. |

### 3. `lib/ui/core/widgets/` — Shared UI Components
| File | Key Symbols | Purpose |
|---|---|---|
| `page_header.dart` | `PageHeader` | Consistent page title, optional subtitle, optional back button, and primary action slot. |
| `sidebar.dart` | `Sidebar` | Persistent desktop `NavigationRail` (`/dashboard`, `/vehicles`) with `Future<void> Function() onLogout` callback for Sign Out. |
| `status_badge.dart` | `StatusBadge` | Color-coded status pill for `VehicleStatus`. |
| `confirm_delete_dialog.dart` | `showConfirmDeleteDialog` | Confirmation `AlertDialog` returning `Future<bool?>` before deleting a vehicle. |

### 4. `lib/ui/features/` — Feature Modules (MVVM)
Each feature keeps **Views** (dumb/UI-only widgets with `TextEditingController`s/`GlobalKey<FormState>`) separated from **ViewModels** (`ChangeNotifier` classes holding loading/error/data state and calling repositories/services).

| Feature | ViewModel (`view_models/`) | View (`views/`) |
|---|---|---|
| `account/` | `AccountViewModel`: `account`, `isLoading`, `isChangingPassword`, `loadAccount()`, `changePassword()` | `AccountScreen`: profile card (username, email, Sign Out) + Change Password form |
| `auth/` | `LoginViewModel`: `isSubmitting`, `errorMessage`, `login()`, `clearError()` | `LoginScreen`: username/email validation, password toggle, links to `/signup` & `/forgot-password` |
| `auth/` | `SignupViewModel`: `isSubmitting`, `errorMessage`, `serverErrors`, `signup()`, `clearErrors()` | `SignupScreen`: registration form with confirm password, server `fieldErrors`, and redirect to `/login` on success |
| `auth/` | `ForgotPasswordViewModel`: `codeSent`, `email`, `requestReset()`, `resetPassword()`, `editEmail()` | `ForgotPasswordScreen`: 2-step email -> 6-digit code + new password flow |
| `dashboard/` | `DashboardViewModel`: `summary`, `vehicles`, `urgentDocuments`, `recentMaintenance`, `totalDrivers`, `expiredDocuments`, `expiringSoonDocuments`, `totalMaintenanceCost`, `loadDashboard()` | `DashboardScreen`: vehicle & compliance KPI rows, Document Expiry Alerts, Recent Maintenance, and Recent Vehicles table |
| `drivers/` | `DriverListViewModel`, `DriverFormViewModel`: driver list, load, save, delete, field error binding | `DriverListScreen`, `DriverFormScreen`: driver registry table + create/edit form |
| `shell/` | — | `ShellScreen`: desktop `Row` with `Sidebar(onLogout: ...)` + `SafeArea(child: child)` |
| `vehicles/` | `VehicleListViewModel`, `VehicleFormViewModel`, `VehicleDetailViewModel`: search/filter/sort/pagination, driver assignment, maintenance & document management | `VehicleListScreen`, `VehicleFormScreen`, `VehicleDetailScreen`: vehicle table, create/edit form, and detail view with maintenance & documents |

---

## Request & Auth Flow

```text
main.dart (AppDependencies)
  └── AuthSession.load() ──► createRouter(dependencies)
                                ├── unauthenticated ──► /login (LoginScreen + LoginViewModel ──► AuthService)
                                └── authenticated   ──► ShellScreen (Sidebar.onLogout ──► AuthService.logout)
                                                          ├── /dashboard (DashboardScreen + DashboardViewModel)
                                                          └── /vehicles/** (VehicleList/Form + ViewModels ──► VehicleRepository)
                                                                └── ApiClient (attaches Bearer JWT; clears session on 401)
```

---

## Conventions for Future Sessions
- **Adding a new feature:** Create `lib/ui/features/<feature>/{views,view_models}/`, inject repositories/services via constructor into the ViewModel, add a factory method in `AppDependencies`, and wire the route in `lib/app/router.dart`.
- **No global singletons:** Never add global instances or `static instance` getters in `data/`; pass dependencies from `AppDependencies`.
- **Verification:** Run `flutter analyze` and `flutter test` from `vms-frontend/` after any change (94 unit/widget tests currently cover `app/`, `data/repositories/`, `data/services/`, `ui/features/**/view_models/`, and `widget_test.dart`).

