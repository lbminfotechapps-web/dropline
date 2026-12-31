import 'package:dropline/core/di/global_di.dart';

import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/core/services/earnings_excel_service.dart';
import 'package:dropline/features/auth/data/model/login_response_model.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/me/presentation/bloc/project_event.dart';
import 'package:dropline/features/me/presentation/bloc/project_state.dart';
import 'package:dropline/features/myMoney/domain/entity/shift_details_entity.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkbloc.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';

class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  late final ProjectBloc _projectBloc;
  late final Myworkbloc _shiftBloc;
  String _userId = '';
  LoginUserModel? _loginUser;
  String? _projectId;
  List<String> _projectIds = [];
  bool _showFilters = false;
  String? _sessionError;
  String _filter = 'All dates';
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _exporting = false;
  String userName = '';

  Color get _background => context.appColors.background;
  Color get _surface => context.appColors.inputBackground;
  Color get _border => context.appColors.border;
  Color get _text => context.appColors.textPrimary;
  Color get _muted => context.appColors.textSecondary;
  Color get _accent => context.appColors.primary;

  @override
  void initState() {
    super.initState();
    _projectBloc = sl<ProjectBloc>();
    _shiftBloc = sl<Myworkbloc>();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    setState(() => _sessionError = null);
    try {
      final loginResponse = await sl<SecureStorage>().readLoginResponse();
      if (!mounted) return;
      setState(() {
        _loginUser = loginResponse?.result.firstOrNull;
        userName = _loginUser?.name ?? '';
        print('user@@@@@@@@@@@@@@@@@@@@@@@@@$userName');
      });
      final userId = _loginUser?.userId.trim() ?? '';
      if (userId.isEmpty) {
        setState(() => _sessionError = 'Sign in to view projects.');
        return;
      }
      _userId = userId;
      _projectBloc.add(FetchProjectsEvent(userId));
    } catch (_) {
      if (mounted) setState(() => _sessionError = 'Unable to load projects.');
    }
  }

  void _loadShifts() {
    if (_projectIds.isEmpty || _userId.isEmpty) return;
    final format = DateFormat('dd-MM-yyyy');
    final from = _fromDate == null ? '' : format.format(_fromDate!);
    final to = _toDate == null ? '' : format.format(_toDate!);
    if (_projectId == null) {
      _shiftBloc.add(GetAllProjectShiftsEvent(_userId, _projectIds, from, to));
      return;
    }
    _shiftBloc.add(GetShiftEvent(_userId, _projectId!, from, to, ''));
  }

  void _selectFilter(String value) {
    final today = DateUtils.dateOnly(DateTime.now());
    setState(() {
      _filter = value;
      _toDate = value == 'All dates' ? null : today;
      _fromDate = switch (value) {
        'This week' => today.subtract(Duration(days: today.weekday - 1)),
        'This month' => DateTime(today.year, today.month),
        _ => null,
      };
    });
    _loadShifts();
  }

  Future<void> _selectDate(bool from) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: (from ? _fromDate : _toDate) ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (!mounted || selected == null) return;
    setState(() {
      _filter = 'Custom';
      if (from) {
        _fromDate = selected;
        _toDate ??= today;
        if (_fromDate!.isAfter(_toDate!)) _toDate = _fromDate;
      } else {
        _toDate = selected;
        _fromDate ??= selected;
        if (_toDate!.isBefore(_fromDate!)) _fromDate = _toDate;
      }
    });
    _loadShifts();
  }

  Future<void> _exportEarnings() async {
    // Prevent multiple export clicks
    if (_exporting) return;

    final projectState = _projectBloc.state;
    final shiftState = _shiftBloc.state;

    final result = shiftState.shiftDetailsResponseEntity?.result;

    // ==========================================
    // VALIDATE DATA
    // ==========================================

    if (projectState is! ProjectLoaded ||
        shiftState.status != Myworkstatus.success ||
        result == null ||
        result.shiftMasters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No earnings data available to export.')),
      );

      return;
    }

    setState(() => _exporting = true);

    try {
      // ==========================================
      // PROJECT NAME MAPPING
      // ==========================================

      final projectNames = {
        for (final project in projectState.projects)
          project.projectId: project.projectName,
      };

      // ==========================================
      // PREPARE EXCEL ROWS
      // ==========================================

      final List<List<Object?>> rows = [];

      for (final master in result.shiftMasters) {
        final projectName = projectNames[master.projectId] ?? '';

        for (final shift in master.shiftDetails) {
          rows.add([
            null, // 1. Date

            userName, // 2. Name

            shift.days, // 3. Day

            projectName, // 4. Project Name

            null, // 5. Shift

            shift.startTime, // 6. Start Time

            shift.endTime, // 7. Finish Time

            num.tryParse(shift.breakTime.toString()) ??
                shift.breakTime, // 8. Break Time

            num.tryParse(shift.unpaidBreakTime.toString()) ??
                shift.unpaidBreakTime, // 9. Unpaid Break Time

            null, // 10. Total Hrs

            null, // 11. Paid Time

            num.tryParse(master.rate.toString()) ?? master.rate, // 12. Rate

            null, // 13. Amount
          ]);
        }
      }

      // ==========================================
      // CHECK EXCEL ROWS
      // ==========================================

      if (rows.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No shift details available to export.'),
          ),
        );

        return;
      }

      // ==========================================
      // GENERATE AND SAVE EXCEL
      // ==========================================

      // ==========================================
      // CHECK EXCEL GENERATION TIME
      // ==========================================

      final totalWatch = Stopwatch()..start();

      final generationWatch = Stopwatch()..start();

      debugPrint('EXCEL_EXPORT: Generation started');

      final file = await EarningsExcelService.generateExcel(rows: rows);

      generationWatch.stop();

      debugPrint(
        'EXCEL_EXPORT: Generation completed in '
        '${generationWatch.elapsedMilliseconds} ms',
      );

      debugPrint('EXCEL_EXPORT: File path: ${file.path}');

      debugPrint('EXCEL_EXPORT: File size: ${await file.length()} bytes');

      debugPrint('EXCEL_EXPORT: Total rows: ${rows.length}');

      if (!mounted) return;

      // ==========================================
      // CHECK EXCEL OPENING TIME
      // ==========================================

      debugPrint('EXCEL_EXPORT: Opening Excel started');

      final openWatch = Stopwatch()..start();

      debugPrint('EXCEL_EXPORT: Opening file started');

      final openResult = await EarningsExcelService.openExcel(file);

      openWatch.stop();

      debugPrint(
        'EXCEL_EXPORT: Open request completed in '
        '${openWatch.elapsedMilliseconds} ms',
      );

      debugPrint('EXCEL_EXPORT: Open result: ${openResult.type}');
      debugPrint('EXCEL_EXPORT: Open message: ${openResult.message}');

      openWatch.stop();
      totalWatch.stop();

      debugPrint(
        'EXCEL_EXPORT: Open request completed in '
        '${openWatch.elapsedMilliseconds} ms',
      );

      debugPrint('EXCEL_EXPORT: Open result: ${openResult.type}');

      debugPrint('EXCEL_EXPORT: Open message: ${openResult.message}');

      debugPrint(
        'EXCEL_EXPORT: Total time: '
        '${totalWatch.elapsedMilliseconds} ms',
      );

      if (!mounted) return;

      if (openResult.type != ResultType.done) {
        // File is saved even if opening fails
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Excel report saved. '
              'Unable to open: ${openResult.message}',
            ),
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Excel Export Error: $error');
      debugPrint('Excel Export StackTrace: $stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to export earnings. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  void dispose() {
    _projectBloc.close();
    _shiftBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: CustomAppBar(
        title: "Earnings",
        actions: [
          TextButton.icon(
            onPressed: _exporting ? null : _exportEarnings,

            icon: _exporting
                ? SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _accent,
                    ),
                  )
                : Icon(Icons.ios_share, color: _text, size: 19),

            label: Text(
              _exporting ? 'Exporting...' : 'Export',
              style: TextStyle(color: _text),
            ),
          ),
          IconButton(
            tooltip: _showFilters ? 'Hide filters' : 'Show filters',
            icon: Icon(
              _showFilters ? Icons.filter_list_off : Icons.filter_list,
              color: _text,
            ),
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ProjectBloc, ProjectState>(
          bloc: _projectBloc,
          listener: (context, state) {
            if (state is ProjectLoaded) {
              final projects = state.projects
                  .where((p) => p.projectId.trim().isNotEmpty)
                  .toList();
              _projectIds = projects.map((p) => p.projectId).toSet().toList();
              if (projects.isEmpty) {
                setState(() => _projectId = null);
              } else {
                if (_projectId != null &&
                    !projects.any((p) => p.projectId == _projectId)) {
                  _projectId = null;
                }
                _loadShifts();
              }
            }
          },
          builder: (context, state) {
            final error =
                _sessionError ?? (state is ProjectError ? state.message : null);
            if (error != null) return _error(error, _loadProjects);
            if (state is ProjectInitial || state is ProjectLoading) {
              return Center(child: CircularProgressIndicator(color: _accent));
            }
            if (state is! ProjectLoaded || state.projects.isEmpty) {
              return Center(
                child: Text(
                  'No projects available',
                  style: TextStyle(color: _muted),
                ),
              );
            }
            final projects = {
              for (final p in state.projects)
                if (p.projectId.trim().isNotEmpty) p.projectId: p,
            };
            if (projects.isEmpty)
              return Center(
                child: Text(
                  'No projects available',
                  style: TextStyle(color: _muted),
                ),
              );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (_showFilters) ...[
                  Text(
                    'Project',
                    style: TextStyle(color: _text, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: _surface,
                      border: Border.all(color: _border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _projectId ?? '',
                        dropdownColor: _surface,
                        style: TextStyle(color: _text, fontSize: 15),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All projects'),
                          ),
                          for (final p in projects.values)
                            DropdownMenuItem(
                              value: p.projectId,
                              child: Text(
                                p.projectName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) {
                          if (id == null) return;
                          final selectedId = id.isEmpty ? null : id;
                          if (selectedId == _projectId) return;
                          setState(() => _projectId = selectedId);
                          _loadShifts();
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      for (final (index, filter) in [
                        'This week',
                        'This month',
                        'All dates',
                      ].indexed) ...[
                        if (index > 0) const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(filter, style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            labelPadding: EdgeInsets.zero,
                            selected: _filter == filter,
                            onSelected: (_) => _selectFilter(filter),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(true),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            textStyle: const TextStyle(fontSize: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _fromDate == null
                                  ? 'From'
                                  : DateFormat('dd-MM-yyyy').format(_fromDate!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            textStyle: const TextStyle(fontSize: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _toDate == null
                                  ? 'To'
                                  : DateFormat('dd-MM-yyyy').format(_toDate!),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                BlocBuilder<Myworkbloc, Myworkstate>(
                  bloc: _shiftBloc,
                  builder: (context, shiftState) {
                    if (shiftState.status == Myworkstatus.initial ||
                        shiftState.status == Myworkstatus.loading) {
                      return Center(
                        child: CircularProgressIndicator(color: _accent),
                      );
                    }
                    if (shiftState.status == Myworkstatus.failure) {
                      return _error(
                        shiftState.errorMessage?.isNotEmpty == true
                            ? shiftState.errorMessage!
                            : 'Unable to load shifts.',
                        _loadShifts,
                      );
                    }
                    final result =
                        shiftState.shiftDetailsResponseEntity?.result;
                    if (result == null || result.shiftMasters.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: context.selectedColor(AppColors.surface),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total rates',
                                  style: TextStyle(color: _muted),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${CountryService.currencySymbol}0.00',
                                  style: TextStyle(
                                    color: _accent,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '-- total hours · 0 rate groups',
                                  style: TextStyle(color: _muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Scheduled shifts',
                            style: TextStyle(
                              color: _text,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _surface,
                              border: Border.all(color: _border),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _projectId == null
                                      ? 'No shifts available for these projects.'
                                      : 'No shifts available for this project.',
                                  style: TextStyle(
                                    color: _text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Time: --',
                                  style: TextStyle(color: _muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }
                    return _shiftResults(result, {
                      for (final p in projects.values)
                        p.projectId: p.projectName,
                    });
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _error(String message, VoidCallback retry) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted),
        ),
        TextButton(onPressed: retry, child: const Text('Retry')),
      ],
    ),
  );

  Widget _shiftResults(
    ShiftResultEntity result,
    Map<String, String> projectNames,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.selectedColor(AppColors.surface),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total rates', style: TextStyle(color: _muted)),
            const SizedBox(height: 8),
            Text(
              '${CountryService.currencySymbol}${result.totalRate.toStringAsFixed(2)}',
              style: TextStyle(
                color: _accent,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${result.totalHrs} total hours · ${result.totalShiftMasters} rate ${result.totalShiftMasters == 1 ? 'group' : 'groups'}',
              style: TextStyle(color: _muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Scheduled shifts',
        style: TextStyle(
          color: _text,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 12),
      for (final master in result.shiftMasters)
        _masterCard(
          master,
          _projectId == null ? projectNames[master.projectId] : null,
        ),
    ],
  );

  Widget _masterCard(
    ShiftMasterEntity master,
    String? projectName,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (projectName != null) ...[
          Text(
            projectName,
            style: TextStyle(color: _text, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          '${CountryService.currencySymbol}${master.rate} / ${master.dayType}',
          style: TextStyle(
            color: _accent,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${master.totalShifts} shifts · ${master.totalHrs} hours',
          style: TextStyle(color: _muted),
        ),
        for (final shift in master.shiftDetails) ...[
          const SizedBox(height: 12),
          Divider(color: _border, height: 1),
          const SizedBox(height: 12),
          Text(
            shift.days,
            style: TextStyle(color: _text, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            '${shift.startTime} – ${shift.endTime}',
            style: TextStyle(color: _text),
          ),
          const SizedBox(height: 4),
          Text(
            'Break: ${shift.breakTime} min · Unpaid: ${shift.unpaidBreakTime} min',
            style: TextStyle(color: _muted),
          ),
        ],
      ],
    ),
  );
}
