import 'package:go_router/go_router.dart';
import '../ui/features/account/views/account_screen.dart';
import '../ui/features/dashboard/views/dashboard_screen.dart';
import '../ui/features/drivers/views/driver_form_screen.dart';
import '../ui/features/drivers/views/driver_list_screen.dart';
import '../ui/features/auth/views/forgot_password_screen.dart';
import '../ui/features/auth/views/login_screen.dart';
import '../ui/features/auth/views/signup_screen.dart';
import '../ui/features/shell/views/shell_screen.dart';
import '../ui/features/vehicles/views/vehicle_detail_screen.dart';
import '../ui/features/vehicles/views/vehicle_form_screen.dart';
import '../ui/features/vehicles/views/vehicle_list_screen.dart';
import 'dependencies.dart';

/// Creates the GoRouter configuration for the VMS app using [dependencies]
/// for route guards, reactive redirects, and ViewModel injection.
GoRouter createRouter(AppDependencies dependencies) {
  final authState = dependencies.authSession;
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authState,
    redirect: (context, state) {
      final loggedIn = authState.isAuthenticated;
      final path = state.uri.path;
      const publicAuthPaths = {'/login', '/signup', '/forgot-password'};
      final onPublicAuthPage = publicAuthPaths.contains(path);

      if (!loggedIn && !onPublicAuthPage) {
        return '/login';
      }

      if (loggedIn && (onPublicAuthPage || path == '/')) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginScreen(viewModel: dependencies.createLoginViewModel()),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) =>
            SignupScreen(viewModel: dependencies.createSignupViewModel()),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => ForgotPasswordScreen(
          viewModel: dependencies.createForgotPasswordViewModel(),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => ShellScreen(
          onLogout: dependencies.authService.logout,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => DashboardScreen(
              viewModel: dependencies.createDashboardViewModel(),
            ),
          ),
          GoRoute(
            path: '/vehicles',
            builder: (context, state) => VehicleListScreen(
              viewModel: dependencies.createVehicleListViewModel(),
            ),
          ),
          GoRoute(
            path: '/vehicles/new',
            builder: (context, state) => VehicleFormScreen(
              viewModel: dependencies.createVehicleFormViewModel(),
            ),
          ),
          GoRoute(
            path: '/vehicles/edit/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'];
              return VehicleFormScreen(
                vehicleId: id,
                viewModel: dependencies.createVehicleFormViewModel(),
              );
            },
          ),
          GoRoute(
            path: '/vehicles/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return VehicleDetailScreen(
                vehicleId: id,
                viewModel: dependencies.createVehicleDetailViewModel(),
              );
            },
          ),
          GoRoute(
            path: '/drivers',
            builder: (context, state) => DriverListScreen(
              viewModel: dependencies.createDriverListViewModel(),
            ),
          ),
          GoRoute(
            path: '/drivers/new',
            builder: (context, state) => DriverFormScreen(
              viewModel: dependencies.createDriverFormViewModel(),
            ),
          ),
          GoRoute(
            path: '/drivers/edit/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'];
              return DriverFormScreen(
                driverId: id,
                viewModel: dependencies.createDriverFormViewModel(),
              );
            },
          ),
          GoRoute(
            path: '/account',
            builder: (context, state) => AccountScreen(
              viewModel: dependencies.createAccountViewModel(),
              onLogout: dependencies.authService.logout,
            ),
          ),
        ],
      ),
    ],
  );
}