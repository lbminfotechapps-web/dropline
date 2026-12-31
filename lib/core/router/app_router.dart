import 'package:dropline/features/areas/presentation/pages/area_editable_pages.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:dropline/features/event/presentation/pages/my_updates_page.dart';
import 'package:dropline/features/certificate/presentation/pages/add_certificate_screen.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/certificate/data/certificat_datasource.dart';
import 'package:dropline/features/certificate/data/repositories.dart';
import 'package:dropline/features/certificate/domain/usecases/certificate_usecase.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_bloc.dart' as certificate;
import 'package:dropline/features/certificate/presentation/pages/certificates.dart';
import 'package:dropline/features/companies/presentation/find_company.dart';
import 'package:dropline/features/masterFlow/presentation/pages/master_flow.dart';
import 'package:dropline/features/masterFlow/presentation/pages/handovers_page.dart';
import 'package:dropline/features/myMoney/presentation/pages/earnings_page.dart';
import 'package:dropline/features/myMoney/presentation/pages/myWork_myMoney.dart';
import 'package:dropline/features/myMoney/presentation/pages/rate_shift_page.dart';
import 'package:dropline/features/profile/presentation/pages/personal_details_page.dart';
import 'package:dropline/features/profile/domain/entities/profile_details.dart';
import 'package:dropline/features/profile/domain/entities/profile_option.dart';
import 'package:dropline/features/profile/presentation/pages/profile.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_overview_page.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_home_page.dart';
import 'package:dropline/features/project_setup/presentation/pages/area_labels.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/features/me/presentation/pages/me.dart';
import 'package:dropline/features/auth/presentation/pages/loginpage.dart';
import 'package:dropline/features/auth/presentation/pages/login_intro_page.dart';
import 'package:dropline/features/auth/presentation/pages/choose_option.dart';
import 'package:dropline/features/dashboard/presentation/pages/dashboard_session_page.dart';
import 'package:dropline/features/event/domain/entities/location_flow_args.dart';

import 'package:dropline/features/event/domain/entities/location_node.dart';
import 'package:dropline/features/event/domain/repositories/location_repository.dart';
import 'package:dropline/features/event/domain/repositories/location_repository_factory.dart';
import 'package:dropline/features/event/domain/repositories/location_selection_repository.dart';
import 'package:dropline/features/event/presentation/cubit/location_list_cubit.dart';
import 'package:dropline/features/event/presentation/cubit/main_area_cubit.dart';
import 'package:dropline/features/event/presentation/cubit/select_location_cubit.dart';
import 'package:dropline/features/event/presentation/cubit/specific_location_cubit.dart';
import 'package:dropline/features/event/presentation/cubit/sub_area_cubit.dart'
    show SubAreaCubit;
import 'package:dropline/features/event/presentation/pages/add_event.dart';
import 'package:dropline/features/event/presentation/pages/location_list_page.dart';
import 'package:dropline/features/event/presentation/pages/main_area_page.dart';
import 'package:dropline/features/event/presentation/pages/select_location_page.dart';
import 'package:dropline/features/event/presentation/pages/specific_location_page.dart';
import 'package:dropline/features/event/presentation/pages/sub_area_page.dart';

import 'package:dropline/features/punch/presentation/pages/punch_out.dart';

import 'package:dropline/features/splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

Widget locationRouteError() {
  return const Scaffold(
    body: Center(child: Text('Event location information not found')),
  );
}

Widget provideLocationRepository({
  required LocationFlowArgs args,
  required Widget child,
}) {
  final repository = sl<LocationRepositoryFactory>().forScope(args.scope);

  return RepositoryProvider<LocationRepository>.value(
    value: repository,
    child: child,
  );
}

class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static const String splash = '/splash';
  static const String login = '/login';
  static const String loginIntro = '/login-intro';
  static const String chooseOption = '/choose-option';
  static const String dashboard = '/dashboard';
  static const String myUpdates = '/my-updates';
  static const String me = '/me';
  static const String projectSetup = '/project-setup';
  static const String projectOverview = '/me/project';
  static const String projectHome = '/me/project-home';
  static const String handovers = '/me/project-home/handovers';
  static const String areaLabels = '/area-labels';
  static const String areas = '/areas';
  static const String addEvent = '/add-event';
  static const String punchOut = '/punchOut';
  static const String mainAreas = '/mainAreas';
  static const String subAreas = '/subAreas';
  static const String locations = '/locations';
  static const String specificLocations = '/specificLocations';
  static const String selectLocation = '/selectLocation';
  static const String masterFlow = '/masterFlow';
  static const String findcompany = '/findcompany';
  static const String certificateList = '/certificateList';

  static const String addCertifiate = '/addCertifiate';
  static const String profile = '/profile';
  static const String personalDetails = '/PersonalDetails';
  static const String droplineCard = '/droplineCard';
  static const String myMoney = '/myMoney';
  static const String rateShift = '/rateShift';
  static const String earnings = '/earnings';
  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: splash,

    routes: [
      GoRoute(
        path: projectSetup,
        builder: (context, state) => ProjectSetupPage(
          projectId: state.uri.queryParameters['projectId'] ?? '',
          companyId: state.uri.queryParameters['companyId'] ?? '',
          projectName:
              state.uri.queryParameters['projectName'] ?? 'Laxmi Gauri',
          companyName: state.uri.queryParameters['companyName'] ?? 'Apex Build',
        ),
      ),
      GoRoute(
        path: areaLabels,
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          return AreaLabels(
            projectName:
                state.uri.queryParameters['projectName'] ?? 'Laxmi Gauri',
            projectId: state.uri.queryParameters['projectId'] ?? '',
            initialLabels: (data?['labels'] as List?)?.cast<String>(),
            initialAboutAreas: data?['aboutAreas'] as String?,
            returnResult: state.uri.queryParameters['edit'] == 'true',
          );
        },
      ),
    GoRoute(
  path: AppRouter.areas,
  builder: (context, state) {
    final projectName =
        state.uri.queryParameters['projectName'] ?? '';

    final projectId =
        state.uri.queryParameters['projectId'] ?? '';

    final loginUserId =
        state.uri.queryParameters['loginUserId'] ?? '';

    final result = state.extra as Map<String, dynamic>?;
    final labels = (result?['labels'] as List?)?.cast<String>();

    return AreaEditablePage(
      projectName: projectName,
      projectId: projectId,
      loginUserId: loginUserId,
      labels: labels ?? const ['Building', 'Level', 'Apartment', 'Room'],
      aboutAreas: result?['aboutAreas'] as String? ?? '',
    );
  },
),

      GoRoute(
        path: chooseOption,
        builder: (context, state) => const ChooseOptionPage(),
      ),
      GoRoute(
        path: AppRouter.addEvent,
        name: 'addEvent',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};

          return AddEventPage(
            isPersonal: extra['isPersonal'] == true,
            hideAddEvent: extra['hideAddEvent'] == true,
            returnToCaller: extra['returnToCaller'] == true,
            projectId: extra['projectId']?.toString() ?? '',
            projectName: extra['projectName']?.toString() ?? '',
          );
        },
      ),
      GoRoute(
        path: splash,
        name: 'splash',
        builder: (context, state) {
          return const SplashScreen();
        },
      ),

      GoRoute(
        path: loginIntro,
        builder: (context, state) => const LoginIntroPage(),
      ),

      GoRoute(
        path: login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      GoRoute(
        path: punchOut,
        name: 'punchOut',
        builder: (context, state) => PunchOutPage(isPersonal: state.extra == true),
      ),

      GoRoute(
        path: AppRouter.mainAreas,
        name: 'mainAreas',
        builder: (context, state) {
          final args = state.extra;

          if (args is! LocationFlowArgs) {
            return locationRouteError();
          }

          return provideLocationRepository(
            args: args,
            child: BlocProvider(
              create: (context) =>
                  MainAreaCubit(context.read<LocationRepository>())
                    ..loadAreas(),
              child: MainAreaPage(flowArgs: args),
            ),
          );
        },
      ),

      GoRoute(
        path: AppRouter.subAreas,
        name: 'subAreas',
        builder: (context, state) {
          final args = state.extra;

          if (args is! LocationFlowArgs ||
              args.mainArea == null ||
              args.mainArea!.level != LocationLevel.mainArea) {
            return locationRouteError();
          }

          return provideLocationRepository(
            args: args,
            child: BlocProvider(
              create: (context) => SubAreaCubit(
                repository: context.read<LocationRepository>(),
                mainAreaId: args.mainArea!.id,
              )..loadSubAreas(),
              child: SubAreaPage(mainArea: args.mainArea!, flowArgs: args),
            ),
          );
        },
      ),

      GoRoute(
        path: AppRouter.locations,
        name: 'locations',
        builder: (context, state) {
          final args = state.extra;

          if (args is! LocationFlowArgs ||
              args.mainArea == null ||
              args.subArea == null ||
              args.mainArea!.level != LocationLevel.mainArea ||
              args.subArea!.level != LocationLevel.subArea ||
              args.subArea!.parentId != args.mainArea!.id) {
            return locationRouteError();
          }

          return provideLocationRepository(
            args: args,
            child: BlocProvider(
              create: (context) => LocationListCubit(
                repository: context.read<LocationRepository>(),
                subAreaId: args.subArea!.id,
              )..loadLocations(),
              child: LocationListPage(
                mainArea: args.mainArea!,
                subArea: args.subArea!,
                flowArgs: args,
              ),
            ),
          );
        },
      ),

      GoRoute(
        path: AppRouter.specificLocations,
        name: 'specificLocations',
        builder: (context, state) {
          final args = state.extra;

          if (args is! LocationFlowArgs ||
              args.mainArea == null ||
              args.subArea == null ||
              args.location == null ||
              args.mainArea!.level != LocationLevel.mainArea ||
              args.subArea!.level != LocationLevel.subArea ||
              args.location!.level != LocationLevel.location ||
              args.subArea!.parentId != args.mainArea!.id ||
              args.location!.parentId != args.subArea!.id) {
            return locationRouteError();
          }

          return provideLocationRepository(
            args: args,
            child: BlocProvider(
              create: (context) => SpecificLocationCubit(
                repository: context.read<LocationRepository>(),
                locationId: args.location!.id,
              )..loadSpecificLocations(),
              child: SpecificLocationPage(
                mainArea: args.mainArea!,
                subArea: args.subArea!,
                location: args.location!,
                flowArgs: args,
              ),
            ),
          );
        },
      ),

      GoRoute(
        path: AppRouter.selectLocation,
        name: 'selectLocation',
        builder: (context, state) {
          final args = state.extra;

          if (args is! LocationFlowArgs) {
            return locationRouteError();
          }

          return provideLocationRepository(
            args: args,
            child: BlocProvider(
              create: (context) => SelectLocationCubit(
                repository: context.read<LocationRepository>(),
                selectionRepository: sl<LocationSelectionRepository>(),
                scope: args.scope,
              )..loadMainAreas(),
              child: SelectLocationPage(flowArgs: args),
            ),
          );
        },
      ),

      GoRoute(
        path: findcompany,
        name: 'findcompany',
        builder: (context, state) {
          return FindCompanyScreen(
            projectId: state.uri.queryParameters['projectId'] ?? '',
            companyId: state.uri.queryParameters['companyId'] ?? '',
            projectName: state.uri.queryParameters['projectName'] ?? '',
          );
        },
      ),
      GoRoute(
        path: certificateList,
        name: 'certificateList',
        builder: (context, state) {
          return BlocProvider(
            create: (_) => certificate.Areabloc(
              areausecase: CertificateUsecase(
                certificateRepository: CertificateRepositoryImp(
                  Certificatedatasource(sl<DioClient>()),
                ),
              ),
            ),
            child: const CertificatesScreen(),
          );
        },
      ),

      GoRoute(
        path: addCertifiate,
        name: 'addCertifiate',
        builder: (context, state) {
          return BlocProvider(
            create: (_) => certificate.Areabloc(
              areausecase: CertificateUsecase(
                certificateRepository: CertificateRepositoryImp(
                  Certificatedatasource(sl<DioClient>()),
                ),
              ),
            ),
            child: const AddCertificateScreen(),
          );
        },
      ),

      GoRoute(
        path: personalDetails,
        name: 'personalDetails',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is ({ProfileDetails details, List<ProfileOption> countries, String? workCountryCode})) {
            return PersonalDetailsPage(
              details: extra.details,
              countries: extra.countries,
              workCountryCode: extra.workCountryCode,
            );
          }
          if (extra
              is ({ProfileDetails details, List<ProfileOption> countries})) {
            return PersonalDetailsPage(
              details: extra.details,
              countries: extra.countries,
            );
          }
          return const PersonalDetailsPage();
        },
      ),

      GoRoute(
        path: profile,
        name: 'profile',
        builder: (context, state) => const MyProfilePage(),
        // builder: (context, state) =>
        //     MePage(onStartWork: () => context.go(dashboard)),
      ),
      GoRoute(
        path: droplineCard,
        name: 'droplineCard',
        builder: (context, state) => const DroplineCard(),

        // builder: (context, state) =>
        //     MePage(onStartWork: () => context.go(dashboard)),
      ),

      GoRoute(
        path: myMoney,
        name: 'myMoney',
        builder: (context, state) => const MyMoneyPage(),

        // builder: (context, state) =>
        //     MePage(onStartWork: () => context.go(dashboard)),
      ),

      GoRoute(
        path: rateShift,
        name: 'rateShift',
        builder: (context, state) => const RateShiftPage(),

        // builder: (context, state) =>
        //     MePage(onStartWork: () => context.go(dashboard)),
      ),
      GoRoute(
        path: earnings,
        name: 'earnings',
        builder: (context, state) => const EarningsPage(),

        // builder: (context, state) =>
        //     MePage(onStartWork: () => context.go(dashboard)),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: dashboard,
                name: 'dashboard',
                builder: (context, state) => DashboardSessionPage(
                  initialProjectFlow: state.extra is DashboardIntroFlow
                      ? state.extra as DashboardIntroFlow
                      : null,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: me,
                name: 'me',
                builder: (context, state) {
                  return MePage();
                  //  MePage(onStartWork: () => context.go(dashboard));
                },
                routes: [
                  GoRoute(
                    path: 'project-home',
                    builder: (context, state) => ProjectHomePage(
                      projectId: state.uri.queryParameters['projectId'] ?? '',
                      companyId: state.uri.queryParameters['companyId'] ?? '',
                      projectName:
                          state.uri.queryParameters['projectName'] ?? '',
                      companyName:
                          state.uri.queryParameters['companyName'] ?? '',
                      projectType:
                          state.uri.queryParameters['projectType'] ??
                          'Business',
                    ),
                    routes: [
                      GoRoute(
                        path: 'handovers',
                        builder: (context, state) => HandoversPage(
                          projectId:
                              state.uri.queryParameters['projectId'] ?? '',
                          companyId:
                              state.uri.queryParameters['companyId'] ?? '',
                          projectName:
                              state.uri.queryParameters['projectName'] ?? '',
                          companyName:
                              state.uri.queryParameters['companyName'] ?? '',
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'project',
                    builder: (context, state) => ProjectOverviewPage(
                      projectId: state.uri.queryParameters['projectId'] ?? '',
                      companyId: state.uri.queryParameters['companyId'] ?? '',
                      projectName:
                          state.uri.queryParameters['projectName'] ?? '',
                      companyName:
                          state.uri.queryParameters['companyName'] ?? '',
                      projectType:
                          state.uri.queryParameters['projectType'] ??
                          'Business',
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: masterFlow,
                name: 'masterFlow',
                builder: (context, state) {
                  return MasterFlowsScreen(
                    projectId: state.uri.queryParameters['projectId'] ?? '',
                    companyId: state.uri.queryParameters['companyId'] ?? '',
                    projectName:
                        state.uri.queryParameters['projectName'] ??
                        'Laxmi Gauri',
                    companyName:
                        state.uri.queryParameters['companyName'] ??
                        'Apex Build',
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: myUpdates,
                name: 'myUpdates',
                builder: (context, state) => const MyUpdatesPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
