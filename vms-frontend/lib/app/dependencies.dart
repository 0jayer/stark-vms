import '../data/repositories/account_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import '../data/services/api_client.dart';
import '../data/services/auth_service.dart';
import '../data/services/auth_session.dart';
import '../ui/features/account/view_models/account_view_model.dart';
import '../ui/features/auth/view_models/forgot_password_view_model.dart';
import '../ui/features/auth/view_models/login_view_model.dart';
import '../ui/features/auth/view_models/signup_view_model.dart';
import '../ui/features/dashboard/view_models/dashboard_view_model.dart';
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
    AccountRepository? accountRepository,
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
    this.accountRepository =
        accountRepository ?? AccountRepository(apiClient: this.apiClient);
  }

  final AppConfig config;
  final AuthSession authSession;
  late final ApiClient apiClient;
  late final AuthService authService;
  late final VehicleRepository vehicleRepository;
  late final AccountRepository accountRepository;

  LoginViewModel createLoginViewModel() =>
      LoginViewModel(authService: authService);

  SignupViewModel createSignupViewModel() =>
      SignupViewModel(authService: authService);

  ForgotPasswordViewModel createForgotPasswordViewModel() =>
      ForgotPasswordViewModel(authService: authService);

  DashboardViewModel createDashboardViewModel() =>
      DashboardViewModel(vehicleRepository: vehicleRepository);

  VehicleListViewModel createVehicleListViewModel() =>
      VehicleListViewModel(vehicleRepository: vehicleRepository);

  VehicleFormViewModel createVehicleFormViewModel() =>
      VehicleFormViewModel(vehicleRepository: vehicleRepository);

  AccountViewModel createAccountViewModel() =>
      AccountViewModel(accountRepository: accountRepository);
}

