import 'core/session/session_monitor.dart';
import 'package:dropline/core/session/session_verification_service.dart';
import 'features/splash.dart' show showDeactivationMessage;
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/features/areas/presentation/bloc/areabloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_text_styles.dart';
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
    if (path == AppRouter.splash || path == AppRouter.login) return;
    final deactivated = await sl<SessionVerificationService>().verify();
    if (!mounted || !deactivated) return;
    router.go(AppRouter.login);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = AppRouter.navigatorKey.currentContext;
      if (context != null) showDeactivationMessage(context);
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
    final currentTheme = ThemeData(
      fontFamily: AppTextStyles.fontFamily,
      textTheme: TextTheme(
        displayLarge: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        displayMedium: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        displaySmall: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        headlineLarge: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        headlineMedium: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        headlineSmall: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        titleLarge: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        titleMedium: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        titleSmall: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        bodySmall: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        labelLarge: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        labelMedium: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        labelSmall: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ).apply(
        fontFamily: AppTextStyles.fontFamily,
      ),
    );

    final whiteTheme = currentTheme.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: WhiteAppTheme.accent,
      ).copyWith(
        primary: WhiteAppTheme.accent,
        surface: WhiteAppTheme.background,
        onSurface: WhiteAppTheme.foreground,
      ),
      scaffoldBackgroundColor: WhiteAppTheme.background,
      extensions: const [
        WhiteAppTheme(),
      ],
    );

    return RepositoryProvider.value(
      value: _themeController,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<DashboardBloc>(
            create: (_) => sl<DashboardBloc>()
         
          ),
          BlocProvider<Areabloc>(
            create: (_) => sl<Areabloc>(),
          ),

          // Add more BLoCs here when needed.
          // BlocProvider<AnotherBloc>(
          //   create: (_) => sl<AnotherBloc>(),
          // ),
        ],
        child: ValueListenableBuilder<bool>(
          valueListenable: _themeController.whiteTheme,
          builder: (context, whiteEnabled, _) {
            return MaterialApp.router(
              title: 'Dropline',
              theme: whiteEnabled ? whiteTheme : currentTheme,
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