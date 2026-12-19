import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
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


class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  late final ProjectBloc _projectBloc;
  late final Myworkbloc _shiftBloc;
  String _userId = '';
  String? _projectId;
  List<String> _projectIds = [];
  bool _showFilters = false;
  String? _sessionError;
  String _filter = 'All dates';
  DateTime? _fromDate;
  DateTime? _toDate;

  Color get _background => context.backgroundColor(AppColors.background);
  Color get _surface => context.surfaceColor(AppColors.inputBackground);
  Color get _border => context.borderColor(AppColors.border);
  Color get _text => context.foregroundColor(AppColors.textPrimary);
  Color get _muted => context.mutedColor(AppColors.textSecondary);
  Color get _accent => context.accentColor(AppColors.primary);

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
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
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
        title: 'Earnings',
        actions: [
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
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final filter in [
                        'This week',
                        'This month',
                        'All dates',
                      ])
                        ChoiceChip(
                          label: Text(filter),
                          selected: _filter == filter,
                          onSelected: (_) => _selectFilter(filter),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(true),
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _fromDate == null
                                ? 'From'
                                : DateFormat('dd-MM-yyyy').format(_fromDate!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(false),
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _toDate == null
                                ? 'To'
                                : DateFormat('dd-MM-yyyy').format(_toDate!),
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
                                  '₹0.00',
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
              '₹${result.totalRate.toStringAsFixed(2)}',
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
          '₹${master.rate} / ${master.dayType}',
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
