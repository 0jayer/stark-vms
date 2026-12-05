import '../data/repositories/account_repository.dart';
import '../data/repositories/dashboard_repository.dart';
import '../data/repositories/driver_repository.dart';
import '../data/repositories/maintenance_repository.dart';
import '../data/repositories/vehicle_document_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import '../data/services/api_client.dart';
import '../data/services/auth_service.dart';
import '../data/services/auth_session.dart';
import '../ui/features/account/view_models/account_view_model.dart';
import '../ui/features/auth/view_models/forgot_password_view_model.dart';
import '../ui/features/auth/view_models/login_view_model.dart';
import '../ui/features/auth/view_models/signup_view_model.dart';
import '../ui/features/dashboard/view_models/dashboard_view_model.dart';
import '../ui/features/drivers/view_models/driver_form_view_model.dart';
import '../ui/features/drivers/view_models/driver_list_view_model.dart';
import '../ui/features/vehicles/view_models/vehicle_detail_view_model.dart';
import '../ui/features/vehicles/view_models/vehicle_form_view_model.dart';
import '../ui/features/vehicles/view_models/vehicle_list_view_model.dart';
import 'config.dart';

/// Application-wide dependency container wiring data services, repositories,
/// and ViewModel factories.
class AppDependencies {
  AppDependencies({
    AppConfig? config,
    AuthSession? authSession,
    ApiClient? apiClient,
    AuthService? authService,
    VehicleRepository? vehicleRepository,
    DriverRepository? driverRepository,
    MaintenanceRepository? maintenanceRepository,
    VehicleDocumentRepository? vehicleDocumentRepository,
    AccountRepository? accountRepository,
    DashboardRepository? dashboardRepository,
  }) : config = config ?? AppConfig.fromEnvironment(),
       authSession = authSession ?? AuthSession() {
    this.apiClient =
        apiClient ??
        ApiClient(config: this.config, tokenProvider: this.authSession);
    this.authService =
        authService ??
        AuthService(client: this.apiClient, session: this.authSession);
    this.vehicleRepository =
        vehicleRepository ?? VehicleRepository(apiClient: this.apiClient);
    this.driverRepository =
        driverRepository ?? DriverRepository(apiClient: this.apiClient);
    this.maintenanceRepository =
        maintenanceRepository ?? MaintenanceRepository(apiClient: this.apiClient);
    this.vehicleDocumentRepository =
        vehicleDocumentRepository ??
        VehicleDocumentRepository(apiClient: this.apiClient);
    this.accountRepository =
        accountRepository ?? AccountRepository(apiClient: this.apiClient);
    this.dashboardRepository =
        dashboardRepository ?? DashboardRepository(apiClient: this.apiClient);
  }

  final AppConfig config;
  final AuthSession authSession;
  late final ApiClient apiClient;
  late final AuthService authService;
  late final VehicleRepository vehicleRepository;
  late final DriverRepository driverRepository;
  late final MaintenanceRepository maintenanceRepository;
  late final VehicleDocumentRepository vehicleDocumentRepository;
  late final AccountRepository accountRepository;
  late final DashboardRepository dashboardRepository;

  LoginViewModel createLoginViewModel() =>
      LoginViewModel(authService: authService);

  SignupViewModel createSignupViewModel() =>
      SignupViewModel(authService: authService);

  ForgotPasswordViewModel createForgotPasswordViewModel() =>
      ForgotPasswordViewModel(authService: authService);

  DashboardViewModel createDashboardViewModel() => DashboardViewModel(
    vehicleRepository: vehicleRepository,
    dashboardRepository: dashboardRepository,
  );

  VehicleListViewModel createVehicleListViewModel() => VehicleListViewModel(
    vehicleRepository: vehicleRepository,
    driverRepository: driverRepository,
  );

  VehicleFormViewModel createVehicleFormViewModel() => VehicleFormViewModel(
    vehicleRepository: vehicleRepository,
    driverRepository: driverRepository,
  );

  VehicleDetailViewModel createVehicleDetailViewModel() => VehicleDetailViewModel(
    vehicleRepository: vehicleRepository,
    maintenanceRepository: maintenanceRepository,
    documentRepository: vehicleDocumentRepository,
  );

  DriverListViewModel createDriverListViewModel() =>
      DriverListViewModel(driverRepository: driverRepository);

  DriverFormViewModel createDriverFormViewModel() =>
      DriverFormViewModel(driverRepository: driverRepository);

  AccountViewModel createAccountViewModel() =>
      AccountViewModel(accountRepository: accountRepository);
}

