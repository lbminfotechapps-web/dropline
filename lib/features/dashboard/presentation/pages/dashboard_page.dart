import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/showcase_once.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'dart:async';
import 'dart:convert';
import 'package:dropline/core/theme/app_text_styles.dart';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/utility/widgets/notification_badge.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/features/dashboard/domain/entity/project_entity.dart';
import 'package:dropline/features/dashboard/presentation/pages/notification.dart';
import 'package:dropline/features/newproject/presentation/pages/new_project.dart';
import 'package:dropline/features/newproject/domain/entity/project_submission.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/dashboard_project_card.dart';
import '../widgets/dashboard_slide_button.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.initialProjectFlow});

  final String? initialProjectFlow;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  String _loginUserId = '';

  StreamSubscription<RemoteMessage>? _notificationSubscription;

  StreamSubscription<RemoteMessage>? _notificationOpenedSubscription;
  final _projectShowcaseKey = GlobalKey();
  late final String _showcaseScope;
  late final ShowcaseView _showcaseView;
  late DateTime _currentTime;
  Timer? _clockTimer;
  DateTime? _lastBackPressed;
  bool _projectValidationAttempted = false;

  bool get _isPersonalProject => _selectedProject?.typeLabel != 'Business';

  DateTime? _editedClockInTime;

  DateTime get _displayClockInTime => _editedClockInTime ?? _currentTime;
  ProjectEntity? _selectedProject;
  bool _projectSelectionChanged = false;
  Future<void> _selectionSave = Future.value();
  bool _isPreparingPunchIn = false;
  bool _isLoggingOut = false;

  String _userName = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _initializeNotificationListener();
    _showcaseScope = 'dashboard-${identityHashCode(this)}';
    _showcaseView = ShowcaseView.register(
      scope: _showcaseScope,
      enableAutoScroll: true,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialProjectFlow != null) return;
      ShowcaseOnce.show(
        id: 'select_project',
        showcase: _showcaseView,
        target: _projectShowcaseKey,
        isMounted: () => mounted,
      );
    });

    _currentTime = DateTime.now();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      final now = DateTime.now();

      setState(() => _currentTime = now);
    });

    loadLoginInData();
    _restoreSelectedProject();
    if (widget.initialProjectFlow == 'Business') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openBusinessProject());
    }
  }

  Future<void> _openBusinessProject() async {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final project = await navigator.push<SubmittedProject>(
      MaterialPageRoute(builder: (_) => const NewProjectPage()),
    );
    if (!mounted || project == null) return;
    await _onProjectSelected(ProjectEntity(
      projectId: project.projectId,
      projectName: project.projectName,
      projectType: project.projectType,
    ));
    if (mounted) openCreatedProjectSetup(navigator, project);
  }

  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      debugPrint('App resumed - Refreshing notifications');

      _fetchNotifications();
    }
  }

  Future<void> _openNotificationPage() async {
    if (_loginUserId.isEmpty || _isLoggingOut) {
      return;
    }

    final dashboardBloc = context.read<DashboardBloc>();

    dashboardBloc.add(NotificationFlushEvent(loginUserId: _loginUserId));

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: dashboardBloc,
          child: NotificationPage(loginUserId: _loginUserId),
        ),
      ),
    );
  }

  void _initializeNotificationListener() {
    // Notification received while app is in foreground.
    _notificationSubscription = FirebaseMessaging.onMessage.listen((
      RemoteMessage message,
    ) {
      debugPrint('========== NEW NOTIFICATION ==========');

      debugPrint('Title: ${message.notification?.title}');

      debugPrint('Body: ${message.notification?.body}');

      debugPrint('Data: ${message.data}');

      _fetchNotifications();
    });

    // User opens application by tapping notification.
    _notificationOpenedSubscription = FirebaseMessaging.onMessageOpenedApp
        .listen((RemoteMessage message) {
          debugPrint('Application opened from notification');

          _fetchNotifications();
        });
  }

  void _fetchNotifications() {
    if (!mounted || _loginUserId.isEmpty || _isLoggingOut) {
      return;
    }

    context.read<DashboardBloc>().add(
      NotificationEvent(loginUserId: _loginUserId),
    );
  }

  Future<void> _editClockInTime() async {
    final initialTime = _displayClockInTime;
    var selectedHour = initialTime.hour;
    var selectedMinute = initialTime.minute;
    var futureTimeSelected = false;
    final hourController = FixedExtentScrollController(
      initialItem: selectedHour,
    );
    final minuteController = FixedExtentScrollController(
      initialItem: selectedMinute,
    );
    TimeOfDay? selectedTime;
    try {
      selectedTime = await showDialog<TimeOfDay>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Widget numberWheel({
              required FixedExtentScrollController controller,
              required int count,
              required int selected,
              required ValueChanged<int> onChanged,
            }) => Expanded(
              child: Container(
                height: 176,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.appColors.inputBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListWheelScrollView.useDelegate(
                  controller: controller,
                  itemExtent: 32,
                  diameterRatio: 2,
                  useMagnifier: true,
                  magnification: 1.1,
                  overAndUnderCenterOpacity: 0.55,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: onChanged,
                  childDelegate: ListWheelChildLoopingListDelegate(
                    children: List.generate(
                      count,
                      (value) => Center(
                        child: Text(
                          value.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: value == selected ? 24 : 20,
                            fontWeight: value == selected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: value == selected
                                ? context.appColors.primary
                                : context.appColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );

            return AlertDialog(
              backgroundColor: context.appColors.surface,
              title: Text(
                'Select Time',
                style: TextStyle(
                  fontSize: 16,
                  color: context.appColors.textPrimary,
                ),
              ),
              content: SizedBox(
                width: 350,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        numberWheel(
                          controller: hourController,
                          count: 24,
                          selected: selectedHour,
                          onChanged: (value) =>
                              setDialogState(() => selectedHour = value),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            ':',
                            style: TextStyle(
                              fontSize: 28,
                              color: context.foregroundColor(
                                AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        numberWheel(
                          controller: minuteController,
                          count: 60,
                          selected: selectedMinute,
                          onChanged: (value) =>
                              setDialogState(() => selectedMinute = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(
                              'Hour',
                              style: TextStyle(
                                color: context.mutedColor(
                                  AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 36),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Minute',
                              style: TextStyle(
                                color: context.mutedColor(
                                  AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (futureTimeSelected) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Clock-in time cannot be in the future.',
                        style: TextStyle(color: context.appColors.error),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.mutedColor(
                      AppColors.textSecondary,
                    ),
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.appColors.primary,
                  ),
                  onPressed: () {
                    final now = DateTime.now();
                    final selected = DateTime(
                      now.year,
                      now.month,
                      now.day,
                      selectedHour,
                      selectedMinute,
                    );
                    if (selected.isAfter(now)) {
                      setDialogState(() => futureTimeSelected = true);
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      TimeOfDay(hour: selectedHour, minute: selectedMinute),
                    );
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      hourController.dispose();
      minuteController.dispose();
    }

    final confirmedTime = selectedTime;
    if (!mounted || confirmedTime == null) return;

    setState(() {
      _editedClockInTime = DateTime(
        initialTime.year,
        initialTime.month,
        initialTime.day,
        confirmedTime.hour,
        confirmedTime.minute,
      );
    });
  }

  // Future<void> _openQrScanner() async {
  //   if (_isApprovingQrLogin) return;
  //   setState(() => _isApprovingQrLogin = true);
  //   try {
  //     final login = await sl<SecureStorage>().readLoginResponse();
  //     if (!mounted) return;
  //     if (login == null ||
  //         !login.status ||
  //         login.result.isEmpty ||
  //         login.result.first.userId.trim().isEmpty ||
  //         login.result.first.mobileNo.trim().isEmpty) {
  //       _showMessage('Please sign in again before approving QR login.');
  //       return;
  //     }
  //     final result = await Navigator.of(
  //       context,
  //     ).push<String>(MaterialPageRoute(builder: (_) => const QrScannerPage()));
  //     if (!mounted || result == null || result.trim().isEmpty) return;
  //     final user = login.result.first;
  //     final message = await QrLoginDatasource(
  //       sl<Dio>(),
  //     ).approve(loginId: user.userId, mobileNo: user.mobileNo, token: result);
  //     if (mounted) _showMessage(message);
  //   } on DioException catch (error) {
  //     if (mounted) {
  //       final statusCode = error.response?.statusCode;
  //       final timedOut =
  //           error.type == DioExceptionType.connectionTimeout ||
  //           error.type == DioExceptionType.receiveTimeout ||
  //           error.type == DioExceptionType.sendTimeout;
  //       _showMessage(
  //         statusCode != null
  //             ? 'QR login request failed (HTTP $statusCode). Please try again.'
  //             : timedOut
  //             ? 'QR login request timed out. Please try again.'
  //             : 'Cannot connect to ${error.requestOptions.uri.host}. Check that your phone is on the server’s network.',
  //       );
  //     }
  //   } on FormatException catch (error) {
  //     if (mounted) _showMessage(error.message);
  //   } catch (_) {
  //     if (mounted) {
  //       _showMessage('Unable to approve QR login. Please try again.');
  //     }
  //   } finally {
  //     if (mounted) setState(() => _isApprovingQrLogin = false);
  //   }
  // }

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);

  _notificationSubscription?.cancel();

  _notificationOpenedSubscription?.cancel();

  _showcaseView.unregister();

  _clockTimer?.cancel();

  super.dispose();
}

  // =========================================
  // SELECT PROJECT
  // =========================================

  // ==========================================
  // SEARCH PROJECT
  // ==========================================

  Future<void> _restoreSelectedProject() async {
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (userId.isEmpty) return;
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('dashboard_selected_project_$userId');
      if (saved == null || !mounted || _projectSelectionChanged) return;
      final data = jsonDecode(saved);
      if (data is! Map ||
          data['id'] is! String ||
          data['name'] is! String ||
          data['type'] is! String ||
          (data['id'] as String).trim().isEmpty)
        return;
      setState(() {
        _selectedProject = ProjectEntity(
          projectId: data['id'] as String,
          projectName: data['name'] as String,
          projectType: data['type'] as String,
        );
      });
    } catch (_) {
      // Ignore an unavailable or invalid saved selection.
    }
  }

  Future<void> _onProjectSelected(ProjectEntity project) async {
    _projectSelectionChanged = true;
    setState(() {
      _selectedProject = project;
      if (project.typeLabel == 'Business') _editedClockInTime = null;
    });

    try {
      _selectionSave = _selectionSave.catchError((_) {}).then((_) async {
        final userId = (await sl<SecureStorage>().getUserId()).trim();
        if (userId.isEmpty) throw StateError('No signed-in user');
        final preferences = await SharedPreferences.getInstance();
        final saved = await preferences.setString(
          'dashboard_selected_project_$userId',
          jsonEncode({
            'id': project.projectId,
            'name': project.projectName,
            'type': project.projectType,
          }),
        );
        if (!saved) throw StateError('Unable to save project');
      });
      await _selectionSave;
    } catch (_) {
      if (mounted) _showMessage('Unable to save the selected project.');
    }

    debugPrint('Selected Project ID: ${project.projectId}');
    debugPrint('Selected Project Name: ${project.projectName}');
  }
  // =========================================
  // CLOCK IN / CLOCK OUT
  // =========================================

  Future<void> _onSlideCompleted() async {
    final bloc = context.read<DashboardBloc>();

    if (_isLoggingOut ||
        _isPreparingPunchIn ||
        bloc.state.punchInStatus == DashboardStatus.loading) {
      return;
    }

    final project = _selectedProject;

    if (project == null) {
      setState(() => _projectValidationAttempted = true);
      return;
    }

    setState(() => _isPreparingPunchIn = true);

    try {
      final login = await sl<SecureStorage>().readLoginResponse();

      if (!mounted) return;

      if (login == null ||
          !login.status ||
          login.result.isEmpty ||
          login.result.first.userId.trim().isEmpty) {
        _showMessage('Please sign in again before clocking in.');
        return;
      }

      final DateTime punchTime = _editedClockInTime ?? DateTime.now();

      final String formattedTime = DateFormat(
        'hh:mm a',
        'en_US',
      ).format(punchTime);

      debugPrint('========== PUNCH IN EVENT ==========');
      debugPrint('User ID: ${login.result.first.userId}');
      debugPrint('Project ID: ${project.projectId}');
      debugPrint('Project Name: ${project.projectName}');
      debugPrint('ID: 0');
      debugPrint('Original Time: $punchTime');
      debugPrint('Formatted inOutTime: $formattedTime');

      bloc.add(
        PunchInEvent(
          loginUserId: login.result.first.userId,
          projectName: project.projectName,
          projectId: project.projectId,
          type: 'Inpunch',
          id: '0',
          inOutTime: formattedTime,
        ),
      );
    } catch (e) {
      debugPrint('Punch In Error: $e');

      if (mounted) {
        _showMessage('Unable to prepare clock in.');
      }
    } finally {
      if (mounted) {
        setState(() => _isPreparingPunchIn = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> loadLoginInData() async {
    try {
      final loginData = await sl<SecureStorage>().readLoginResponse();

      if (!mounted) return;

      if (loginData == null ||
          !loginData.status ||
          loginData.result.isEmpty ||
          loginData.result.first.name.trim().isEmpty ||
          loginData.result.first.userId.trim().isEmpty) {
        _showMessage('Please sign in again before clocking in.');

        return;
      }

      final user = loginData.result.first;

      setState(() {
        _userName = user.name.trim();
        _loginUserId = user.userId.trim();
      });

      // Fetch notifications immediately.
      _fetchNotifications();
    } catch (e) {
      debugPrint('Error loading Login data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: Theme.of(context).platform != TargetPlatform.android,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPressed != null &&
            now.difference(_lastBackPressed!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressed = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit'),
              duration: Duration(seconds: 2),
            ),
          );
      },
      child: Scaffold(
        backgroundColor: context.appColors.background,
        appBar: CustomAppBar(
          title: '',
          showBackButton: false,
          actions: [NotificationBadge(onTap: _openNotificationPage)],
        ),
        body: BlocConsumer<DashboardBloc, DashboardState>(
          listenWhen: (previous, current) =>
              previous.punchInStatus != current.punchInStatus,
          listener: (context, state) async {
            if (state.punchInStatus == DashboardStatus.failure) {
              _showMessage(state.errorMessage);
            } else if (state.punchInStatus == DashboardStatus.success) {
              clockSessionChanges.value = true;
              await context.push(
                AppRouter.addEvent,
                extra: {
                  'isPersonal': _isPersonalProject,
                  'hideAddEvent': _isPersonalProject,
                  'projectId': _selectedProject?.projectId,
                  'projectName': _selectedProject?.projectName,
                },
              );
              if (!context.mounted) return;
              context.push(AppRouter.punchOut, extra: _isPersonalProject);
            }
          },
          builder: (context, state) => _buildDashboard(context, state),
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, DashboardState state) {
    final isLoading =
        _isPreparingPunchIn || state.punchInStatus == DashboardStatus.loading;
    final time = _displayClockInTime;
    String two(int value) => value.toString().padLeft(2, '0');
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 390 || constraints.maxHeight < 650;
          final verticalPadding = compact ? 16.0 : 24.0;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  verticalPadding,
                  16,
                  verticalPadding,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - verticalPadding * 2)
                        .clamp(0.0, double.infinity),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(flex: 2),
                        Text(
                          'Clock in',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                            color: context.appColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          DateFormat('EEEE').format(time),
                          textAlign: TextAlign.center,
                          style: context.appText.bodyMedium,
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(time),
                          textAlign: TextAlign.center,
                          style: context.appText.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        '${two(time.hour)}:${two(time.minute)}',
                                    style: context
                                        .themedText(AppTextStyles.displayMedium)
                                        .copyWith(
                                          fontSize: compact ? 44 : 56,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                  TextSpan(
                                    text: ':${two(time.second)}',
                                    style: context
                                        .themedText(AppTextStyles.displaySmall)
                                        .copyWith(
                                          fontSize: compact ? 26 : 30,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                ],
                              ),
                              style: context
                                  .themedText(AppTextStyles.displayMedium)
                                  .copyWith(
                                    color: context.foregroundColor(
                                      const Color(0xFFF8FAFC),
                                    ),
                                    height: 1.1,
                                  ),
                            ),
                          ),
                        ),
                        if (_isPersonalProject)
                          Center(
                            child: TextButton.icon(
                              onPressed: _editClockInTime,
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit'),
                              style: TextButton.styleFrom(
                                foregroundColor: context.mutedColor(
                                  Color(0xFFADC6D9),
                                ),
                                textStyle: context.themedText(
                                  AppTextStyles.labelMedium,
                                ),
                              ),
                            ),
                          ),
                        const Spacer(flex: 5),
                        Showcase(
                          key: _projectShowcaseKey,
                          scope: _showcaseScope,
                          title: 'Choose your project',
                          description:
                              'Select the project you are working on before clocking in.',
                          child: DashboardProjectCard(
                            openOnStart: widget.initialProjectFlow == 'Personal',
                            selectedProject: _selectedProject,
                            showError:
                                _projectValidationAttempted &&
                                _selectedProject == null,
                            onProjectSelected: _onProjectSelected,
                          ),
                        ),
                        SizedBox(height: compact ? 20 : 28),
                        DashboardSlideButton(
                          isLoading: isLoading,
                          isClockedIn: false,
                          onCompleted: _onSlideCompleted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
