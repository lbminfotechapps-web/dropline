import 'package:dropline/core/theme/app_theme_main.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_bloc.dart';

import 'core/session/session_monitor.dart';
import 'package:dropline/core/session/session_verification_service.dart';
import 'features/splash.dart' show showDeactivationMessage;
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/features/areas/presentation/bloc/areabloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/router/app_router.dart';

import 'core/theme/app_theme.dart';

import 'features/dashboard/presentation/bloc/dashboard_bloc.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _themeController = AppThemeController();

  late final SessionMonitor _monitor;

  @override
  void initState() {
    super.initState();

    _monitor = SessionMonitor(_verifySession);
  }

  Future<void> _verifySession() async {
    final router = AppRouter.router;

    final path = router.routeInformationProvider.value.uri.path;

    if (path == AppRouter.splash || path == AppRouter.login) {
      return;
    }

    final deactivated = await sl<SessionVerificationService>().verify();

    if (!mounted || !deactivated) return;

    router.go(AppRouter.login);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = AppRouter.navigatorKey.currentContext;

      if (context != null) {
        showDeactivationMessage(context);
      }
    });
  }

  @override
  void dispose() {
    _monitor.dispose();
    _themeController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: _themeController,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<DashboardBloc>(create: (_) => sl<DashboardBloc>()),
          BlocProvider<Areabloc>(create: (_) => sl<Areabloc>()),
           BlocProvider<SubCompanyBloc>(create: (_) => sl<SubCompanyBloc>()),
        ],
        child: ValueListenableBuilder<bool>(
          valueListenable: _themeController.whiteTheme,
          builder: (context, whiteEnabled, _) {
            return MaterialApp.router(
              title: 'Dropline',

              // GLOBAL THEME
              theme: AppTheme.white,
              darkTheme: AppTheme.blue,

              // THEME SELECTION
              themeMode: whiteEnabled ? ThemeMode.light : ThemeMode.dark,

              themeAnimationDuration: Duration.zero,
              debugShowCheckedModeBanner: false,
              routerConfig: AppRouter.router,
            );
          },
        ),
      ),
    );
  }
}
