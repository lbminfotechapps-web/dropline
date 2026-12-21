import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/showcase_once.dart';
import 'dart:async';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/utility/widgets/app_toast.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:dropline/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:showcaseview/showcaseview.dart';

import 'package:dropline/features/event/data/repositories/event_draft_store.dart';
import '../widgets/punch_event_records.dart';
import '../widgets/punch_out_slide_bar.dart';

class PunchOutPage extends StatefulWidget {
  const PunchOutPage({
    super.key,
    this.isPersonal = false,
    this.inHomeShell = false,
    this.onClockedOut,
  });

  final bool isPersonal;
  final bool inHomeShell;
  final VoidCallback? onClockedOut;

  @override
  State<PunchOutPage> createState() => _PunchOutPageState();
}

class _PunchOutPageState extends State<PunchOutPage>
    with WidgetsBindingObserver {
  final _workDetailsShowcaseKey = GlobalKey();
  late final String _showcaseScope;
  late final ShowcaseView _showcaseView;
  final _draftStore = EventDraftStore();
  late final DashboardBloc _clockOutBloc;
  List<EventDraftRecord> _records = [];
  String? _recordsError;
  Timer? _clockTimer;
  DateTime _currentTime = DateTime.now();
  DateTime? _punchInTime;

  @override
  void initState() {
    super.initState();
    _clockOutBloc = sl<DashboardBloc>();
    _showcaseScope = 'punch-out-${identityHashCode(this)}';
    _showcaseView = ShowcaseView.register(
      scope: _showcaseScope,
      enableAutoScroll: true,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ShowcaseOnce.show(
        id: 'work_details',
        showcase: _showcaseView,
        target: _workDetailsShowcaseKey,
        isMounted: () => mounted,
      );
    });
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateTime();
    });
    loadPunchInData();
  }

  void _updateTime() {
    if (!mounted) return;
    setState(() => _currentTime = DateTime.now());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _updateTime();
  }

  String get sessionDate {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final date = _punchInTime ?? _currentTime;

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  void dispose() {
    _showcaseView.unregister();
    _clockTimer?.cancel();
    _clockOutBloc.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String projectName = '';
  String inTime = '';

  bool isLoading = true;
  bool _isClockingOut = false;
  String get workedDuration {
    final start = _punchInTime;
    if (start == null) return '--:--:--';
    final elapsed = _currentTime.difference(start);
    final seconds = elapsed.isNegative ? 0 : elapsed.inSeconds;
    return '${(seconds ~/ 3600).toString().padLeft(2, '0')}:'
        '${(seconds ~/ 60 % 60).toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
  }

  String get clockOutTime =>
      '${_currentTime.hour.toString().padLeft(2, '0')}:'
      '${_currentTime.minute.toString().padLeft(2, '0')}:'
      '${_currentTime.second.toString().padLeft(2, '0')}';
  final String workType = 'EVENT';

  DateTime? _parsePunchIn(String date, String time) {
    final timestamp = DateTime.tryParse(time.trim());
    if (timestamp != null) return timestamp.toLocal();
    final combined = '${date.trim()} ${time.trim()}';
    final iso = DateTime.tryParse(combined);
    if (iso != null) return iso.toLocal();
    for (final datePattern in ['dd-MM-yyyy', 'dd/MM/yyyy', 'yyyy-MM-dd']) {
      for (final timePattern in ['HH:mm:ss', 'HH:mm', 'h:mm:ss a', 'h:mm a']) {
        try {
          return DateFormat('$datePattern $timePattern').parseStrict(combined);
        } on FormatException {
          // Try the next supported date and time format.
        }
      }
    }
    return null;
  }

  Future<void> loadPunchInData() async {
    try {
      final punchData = await sl<SecureStorage>().readPunchInResult();

      if (!mounted) return;

      // Check whether saved Punch In data exists
      if (punchData.isEmpty) {
        debugPrint('No saved Punch In data found');

        setState(() {
          isLoading = false;
        });

        return;
      }

      final punch = punchData.first;

      final savedPunchTime = punch.inpunchTime.trim();
      // Older saved sessions may only contain fld_time.
      final time = savedPunchTime.isNotEmpty
          ? savedPunchTime
          : punch.time.trim();
      final punchInTime = _parsePunchIn(punch.date, time);
      setState(() {
        _punchInTime = punchInTime;
        _currentTime = DateTime.now();
        inTime = punchInTime == null
            ? time
            : DateFormat.jm().format(punchInTime);
        projectName = punch.projectName.trim();
        isLoading = false;
      });

      await _loadRecords();

      debugPrint('In Time: $inTime');
      debugPrint('Project Name: $projectName');
      debugPrint('InPunch ID: ${punch.inpunchId}');
    } catch (e) {
      debugPrint('Error loading Punch In data: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _loadRecords() async {
    try {
      final login = await sl<SecureStorage>().readLoginResponse();
      final userId = login != null && login.result.isNotEmpty
          ? login.result.first.userId
          : 'local';
      final records = await _draftStore.records(
        userId: userId,
        project: projectName,
      );
      if (!mounted) return;
      setState(() {
        _records = records;
        _recordsError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _recordsError = 'Unable to load saved events.');
      }
    }
  }

  Future<void> _onAddWorkDetails() async {
    try {
      // Read saved Punch In result
      final punchData = await sl<SecureStorage>().readPunchInResult();

      if (!mounted) return;

      // Get first Punch In record
      final punch = punchData.first;

      // Read Project ID and Project Name
      final String selectedProjectId = punch.projectId.trim();
      final String selectedProjectName = punch.projectName.trim();

      debugPrint('Project ID: $selectedProjectId');
      debugPrint('Project Name: $selectedProjectName');
      debugPrint('InPunch ID: ${punch.inpunchId}');

      // Navigate to Add Event screen
      await context.push(
        AppRouter.addEvent,
        extra: {
          'isPersonal': widget.isPersonal,
          'hideAddEvent': widget.isPersonal,
          'projectId': selectedProjectId,
          'projectName': selectedProjectName,
        },
      );
      if (mounted) await _loadRecords();
    } catch (e) {
      debugPrint('Read Punch In Error: $e');

      if (!mounted) return;
    }
  }

  Future<void> _onClockOut() async {
    if (isLoading || _isClockingOut) return;
    setState(() => _isClockingOut = true);

    try {
      final storage = sl<SecureStorage>();
      final userId = (await storage.getUserId()).trim();
      final punches = await storage.readPunchInResult();
      if (!mounted) return;
      if (userId.isEmpty ||
          punches.isEmpty ||
          punches.first.inpunchId.trim().isEmpty) {
        throw StateError('Unable to find the active clock-in.');
      }
      final punch = punches.first;
      _clockOutBloc.add(
        PunchInEvent(
          loginUserId: userId,
          projectName: punch.projectName,
          projectId: punch.projectId,
          type: 'Outpunch',
          id: punch.inpunchId,
        ),
      );
    } catch (error) {
      debugPrint('Error clocking out: $error');
      if (mounted) {
        setState(() => _isClockingOut = false);
        AppToast.error('Unable to clock out. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep device font preferences within the limits of this compact layout.
    // Apply this to the whole page, including event cards and the slide button.
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: 1.1,
      child: BlocListener<DashboardBloc, DashboardState>(
        bloc: _clockOutBloc,
        listenWhen: (previous, current) =>
            previous.punchInStatus != current.punchInStatus,
        listener: (context, state) {
          if (state.punchInStatus == DashboardStatus.success) {
            clockSessionChanges.value = false;
            if (widget.onClockedOut != null) {
              widget.onClockedOut!();
            } else {
              context.go(AppRouter.dashboard);
            }
            AppToast.success('Clocked out successfully.');
          } else if (state.punchInStatus == DashboardStatus.failure) {
            setState(() => _isClockingOut = false);
            AppToast.error(state.errorMessage);
          }
        },
        child: _buildPage(context),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(AppColors.background),
      appBar: CustomAppBar(
        title: projectName.isEmpty ? 'No Project Selected' : projectName,
        showBackButton: false,
        // titleIcon: const Icon(
        //   Icons.shopping_bag_outlined,
        //   color: Color(0xFFADC6D9),
        //   size: 22,
        // ),
      ),
      body: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Clocked in',
                            style: TextStyle(
                              color: context.foregroundColor(Colors.white),
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.circle,
                            color: context.accentColor(AppColors.primary),
                            size: 11,
                          ),
                          const Spacer(),
                          Text(
                            'Started ${inTime.isEmpty ? '--:--' : inTime}',
                            style: TextStyle(
                              color: context.mutedColor(
                                AppColors.textSecondary,
                              ),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: workedDuration.substring(
                                            0,
                                            workedDuration.lastIndexOf(':'),
                                          ),
                                        ),
                                        TextSpan(
                                          text: workedDuration.substring(
                                            workedDuration.lastIndexOf(':'),
                                          ),
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    style: TextStyle(
                                      color: context.foregroundColor(
                                        Colors.white,
                                      ),
                                      fontSize: 42,
                                      fontWeight: FontWeight.w500,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Time worked',
                                  style: TextStyle(
                                    color: context.mutedColor(
                                      AppColors.textSecondary,
                                    ),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Showcase(
                            key: _workDetailsShowcaseKey,
                            scope: _showcaseScope,
                            title: 'Add your work details',
                            description:
                                'Tap Add More to record photos, notes, audio and PDFs.',
                            disposeOnTap: true,
                            onTargetClick: _onAddWorkDetails,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton(
                                  onPressed: isLoading || _isClockingOut
                                      ? null
                                      : _onAddWorkDetails,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: context.accentColor(
                                      AppColors.primary,
                                    ),
                                    foregroundColor:
                                        WhiteAppTheme.isEnabled(context)
                                        ? Colors.white
                                        : AppColors.primaryText,
                                    minimumSize: const Size(150, 60),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'Add More',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const Text(
                                        'PDF, Note, Photo, Audio',
                                        style: TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (_recordsError != null)
                        TextButton(
                          onPressed: _loadRecords,
                          child: Text('$_recordsError Tap to retry.'),
                        ),
                      Expanded(
                        child: PunchEventRecords(
                          records: _records,
                          onChanged: _loadRecords,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: PunchOutSlideBar(
                  isLoading: isLoading || _isClockingOut,
                  onCompleted: _onClockOut,
                ),
              ),
              if (!widget.inHomeShell)
                SizedBox(
                  height: 58,
                  child: Row(
                    children: [
                      _navigationTab(
                        'Dashboard',
                        Icons.dashboard_rounded,
                        AppRouter.dashboard,
                        true,
                      ),
                      _navigationTab(
                        'Workspace',
                        Icons.scatter_plot_outlined,
                        AppRouter.me,
                        false,
                      ),
                      _navigationTab(
                        'Records',
                        Icons.folder_outlined,
                        AppRouter.myUpdates,
                        false,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationTab(
    String label,
    IconData icon,
    String route,
    bool selected,
  ) {
    final color = selected
        ? context.accentColor(AppColors.primary)
        : context.mutedColor(const Color(0xFFADC6D9));
    return Expanded(
      child: InkWell(
        onTap: () => context.go(route),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (route == AppRouter.dashboard)
                AnimatedClockIcon(color: color)
              else
                Icon(icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(color: color, fontSize: 12, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
