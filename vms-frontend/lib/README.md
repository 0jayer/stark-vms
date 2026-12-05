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
        ├── auth/                 # Login feature (views + view_models)
        ├── dashboard/            # Fleet overview feature (views + view_models)
        ├── shell/                # Authenticated desktop shell layout
        └── vehicles/             # Vehicle list & create/edit form
```

---

## Folder-by-Folder Reference

### 1. `lib/app/` — Application Wiring & Configuration
| File | Key Symbols | Purpose |
|---|---|---|
| `config.dart` | `AppConfig` | Compile-time config via `--dart-define=API_BASE_URL=...` (defaults to `http://localhost:8080`, `10s` timeout). |
| `dependencies.dart` | `AppDependencies` | Composition root instantiating `AppConfig`, `AuthSession`, `ApiClient`, `AuthService`, `VehicleRepository`, and ViewModel factories (`createLoginViewModel()`, `createSignupViewModel()`, `createForgotPasswordViewModel()`, `createDashboardViewModel()`, `createVehicleListViewModel()`, `createVehicleFormViewModel()`). |
| `router.dart` | `createRouter(AppDependencies)` | `GoRouter` with `refreshListenable: dependencies.authSession`, auth redirect guard (`/login`, `/signup`, `/forgot-password` <-> `/dashboard`), and `ShellRoute` wrapping `/dashboard`, `/vehicles`, `/vehicles/new`, `/vehicles/edit/:id`. |
| `theme.dart` | `AppTheme` | Material 3 light theme and Stark Group palette (`deepBlue`, `corporateBlue`, `successGreen` for active/success only, `errorRed` for delete/errors only). |

### 2. `lib/data/` — Data Layer

#### `lib/data/models/`
| File | Key Symbols | Purpose |
|---|---|---|
| `vehicle.dart` | `Vehicle`, `VehicleStatus` | `Vehicle` immutable model (`id`, `vehicleNumber`, `company`, `type`, `brand`, `model`, `status`) with `fromJson`, `toJson`, `copyWith`. `VehicleStatus` (`active`, `inactive`, `maintenance`) maps to/from backend strings (`ACTIVE`, `MAINTENANCE`, `INACTIVE`). |
| `user_account.dart` | `UserAccount` | Immutable account profile model (`id`, `username`, `email`) with `fromJson`. |

#### `lib/data/repositories/`
| File | Key Symbols | Purpose |
|---|---|---|
| `vehicle_repository.dart` | `VehicleRepository` | Pure data-access repository wrapping `ApiClient` (`getVehicles()`, `getVehicle(id)`, `createVehicle(v)`, `updateVehicle(v)`, `deleteVehicle(id)`). Strips `id` in `_body(vehicle)` for `POST`/`PUT`. Holds **no** UI loading/error state. |
| `account_repository.dart` | `AccountRepository` | Stateless repository wrapping `ApiClient` (`getAccount()` via `GET /api/account`, `changePassword(...)` via `PUT /api/account/password`). |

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
| `dashboard/` | `DashboardViewModel`: `vehicles`, `isLoading`, `errorMessage`, `totalCount`, `activeCount`, `maintenanceCount`, `inactiveCount`, `recentVehicles`, `loadVehicles()` | `DashboardScreen`: metric cards + recent vehicles table |
| `shell/` | — | `ShellScreen`: desktop `Row` with `Sidebar(onLogout: ...)` + `SafeArea(child: child)` |
| `vehicles/` | `VehicleListViewModel`: `vehicles`, `isLoading`, `errorMessage`, `loadVehicles()`, `deleteVehicle(id)` | `VehicleListScreen`: vehicles `DataTable` + delete confirmation snackbar |
| `vehicles/` | `VehicleFormViewModel`: `isLoadingExisting`, `loadError`, `isSaving`, `formError`, `serverErrors`, `loadVehicle(rawId)`, `saveVehicle()`, `clearErrors()` | `VehicleFormScreen`: create/edit form binding server `fieldErrors` to `TextFormField` validators |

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
- **Verification:** Run `flutter analyze` and `flutter test` from `vms-frontend/` after any change (48 unit/widget tests currently cover `app/`, `data/repositories/`, `data/services/`, `ui/features/**/view_models/`, and `widget_test.dart`).

