import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/core/session/session_verification_service.dart';
import 'dart:async';
import 'dart:io';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/app_background.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

void showDeactivationMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Your account has been deactivated.')),
  );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  Timer? _navigationTimer;

  // NEW: Country initialization future.
  late final Future<void> _countryInitialization;

  @override
  void initState() {
    super.initState();

    // ==========================================
    // NEW: INITIALIZE COUNTRY IN BACKGROUND
    // ==========================================

    _countryInitialization = CountryService.initialize();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.7,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    _navigationTimer = Timer(const Duration(seconds: 2), _navigate);
  }

  Future<void> _navigate() async {
    String destination = AppRouter.login;

    // ==========================================
    // STEP 0: COMPLETE COUNTRY INITIALIZATION
    // ==========================================

    try {
      await _countryInitialization;

      debugPrint('Splash Country Code: ${CountryService.countryCode}');
    } catch (e) {
      debugPrint('Splash country detection error: $e');
    }

    if (!mounted) return;

    try {
      final secureStorage = sl<SecureStorage>();

      if (Platform.isIOS) {
        await secureStorage.resetSessionOnFreshIosInstall();
      }

      // ==========================================
      // STEP 1: CHECK LOGIN USER ID
      // ==========================================

      final loginResponse = await secureStorage.readLoginResponse();

      final String userId =
          loginResponse != null && loginResponse.result.isNotEmpty
          ? loginResponse.result.first.userId.trim()
          : '';

      debugPrint('Splash User ID: $userId');

      // ==========================================
      // STEP 2: CHECK USER LOGIN STATUS
      // ==========================================

      if (userId.isNotEmpty) {
        if (await sl<SessionVerificationService>().verify()) {
          if (!mounted) return;

          context.go(AppRouter.login);

          showDeactivationMessage(context);

          return;
        }

        destination = AppRouter.dashboard;

        // ==========================================
        // STEP 3: READ SAVED PUNCH IN RESULT
        // ==========================================

        final punchResult = await secureStorage.readPunchInResult();

        if (punchResult.isNotEmpty) {
          final punch = punchResult.first;

          final String punchStatus = punch.status.trim();

          debugPrint('Splash Punch ID: ${punch.inpunchId}');
          debugPrint('Splash Punch Status: $punchStatus');
          debugPrint('Splash Project ID: ${punch.projectId}');
          debugPrint('Splash Project Name: ${punch.projectName}');

          // ==========================================
          // STEP 4: NAVIGATE BASED ON PUNCH STATUS
          // ==========================================

          if (punch.userId.trim() == userId) {
            if (punchStatus == '1') {
              destination = AppRouter.addEvent;
            } else if (punchStatus == '0') {
              destination = AppRouter.dashboard;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Splash navigation error: $e');

      destination = AppRouter.login;
    }

    if (!mounted) return;

    debugPrint('Splash Navigate To: $destination');

    context.go(destination);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final whiteTheme = WhiteAppTheme.isEnabled(context);
    return Scaffold(
      body: SizedBox.expand(
        child: AppBackground(
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _opacityAnimation.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: child,
                  ),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!whiteTheme)
                    Image.asset('assets/images/glow.png', fit: BoxFit.contain),
                  Image.asset(
                    whiteTheme
                        ? 'assets/images/app_logo-light.jpeg'
                        : 'assets/images/app_logo-dark.png',
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }

// class _SplashScreenState extends State<SplashScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _opacityAnimation;

//   @override
//   void initState() {
//     super.initState();

//     // Initialize animation controller
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1200),
//     );

//     // Scale animation
//     _scaleAnimation = Tween<double>(
//       begin: 0.7,
//       end: 1.0,
//     ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

//     // Opacity animation
//     _opacityAnimation = Tween<double>(
//       begin: 0.0,
//       end: 1.0,
//     ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

//     // Start animation
//     _controller.forward();

//     // Navigation disabled
//     // No timer or navigation call
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       // backgroundColor: AppColors.background,
//       body: SizedBox.expand(
//         child: DashboardBackground(
//           child: Center(
//             child: AnimatedBuilder(
//               animation: _controller,
//               builder: (context, child) {
//                 return Opacity(
//                   opacity: _opacityAnimation.value,
//                   child: Transform.scale(
//                     scale: _scaleAnimation.value,
//                     child: child,
//                   ),
//                 );
//               },
//               child: Stack(
//                 alignment: Alignment.center,
//                 children: [
//                   Image.asset('assets/images/glow.png', fit: BoxFit.contain),
//                   Image.asset(
//                     'assets/images/app_logo.png',
//                     fit: BoxFit.contain,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
