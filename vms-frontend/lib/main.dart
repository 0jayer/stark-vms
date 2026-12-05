import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app/dependencies.dart';
import 'app/router.dart';
import 'app/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies();
  // Restore a saved token (if still valid) before the router first runs.
  await dependencies.authSession.load();
  runApp(VmsApp(dependencies: dependencies));
}

/// Root widget for the Stark Group Vehicle Management System frontend.
class VmsApp extends StatefulWidget {
  const VmsApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  @override
  State<VmsApp> createState() => _VmsAppState();
}

class _VmsAppState extends State<VmsApp> {
  late final AppDependencies _dependencies;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _dependencies = widget.dependencies ?? AppDependencies();
    _router = createRouter(_dependencies);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Stark Group VMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}