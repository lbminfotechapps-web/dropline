import 'dart:convert';

import 'package:dropline/features/myMoney/presentation/pages/rate_shift_storage.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkbloc.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/me/presentation/bloc/project_event.dart';
import 'package:dropline/features/me/presentation/bloc/project_state.dart';
import 'package:dropline/features/me/domain/entities/project_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RateShiftPage extends StatefulWidget {
  const RateShiftPage({super.key});

  @override
  State<RateShiftPage> createState() => _RateShiftPageState();
}

class _RateShiftPageState extends State<RateShiftPage> {
  Color get primaryColor => context.appColors.primary;
  Color get textColor => context.appColors.textPrimary;
  Color get borderColor => context.appColors.border;
  Color get cardColor => context.appColors.cardBackground;
  Color get inputColor => context.appColors.inputBackground;
  Color get mutedColor => context.appColors.textSecondary;
  Color get selectedTextColor => context.appColors.buttonText;

  final TextEditingController _rateController = TextEditingController();
  final FocusNode _rateFocus = FocusNode();
  final FocusNode _projectFocus = FocusNode();
  bool _projectPrompted = false;
  final GlobalKey _projectFieldKey = GlobalKey();
  final GlobalKey _rateFieldKey = GlobalKey();

  late final ProjectBloc _projectBloc;
  late final Myworkbloc _myWorkBloc;
  bool _saving = false;
  bool _allowPop = false;
  bool _showRequiredErrors = false;
  bool get _invalidRate {
    final rate = double.tryParse(_rateController.text.trim());
    return rate == null || !rate.isFinite;
  }

  String? _breakError(ShiftData shift, {required bool unpaid}) {
    final value = int.tryParse(
      (unpaid ? shift.unpaidBreakController : shift.breakController).text
          .trim(),
    );
    if (value == null)
      return 'Enter ${unpaid ? 'unpaid break' : 'break time'} (0 if none)';
    final startTime = shift.startTime;
    final finishTime = shift.finishTime;
    if (startTime != null && finishTime != null) {
      final start = startTime.hour * 60 + startTime.minute;
      final end = finishTime.hour * 60 + finishTime.minute;
      final duration = (end - start + 1440) % 1440;
      if (!unpaid && duration > 0 && value > duration) {
        return 'Exceeds shift duration';
      }
    }
    final breakTime = int.tryParse(shift.breakController.text.trim());
    if (unpaid && breakTime != null && value > breakTime)
      return 'Exceeds break time';
    return null;
  }

  String? _selectedProjectId;
  String? _projectLoadError;
  String _rateType = 'Day';

  final List<ShiftData> _shifts = [ShiftData()];
  int _projectSelectionVersion = 0;
  bool _loadingProjectForm = false;
  String _savedForm = '';

  Map<String, dynamic> _formData() {
    final shift = _shifts.first;
    return {
      'rate': _rateController.text.trim(),
      'rateType': _rateType,
      'startTime': shift.startTime == null
          ? null
          : _formatTime(shift.startTime!),
      'finishTime': shift.finishTime == null
          ? null
          : _formatTime(shift.finishTime!),
      'breakTime': shift.breakController.text.trim(),
      'unpaidBreak': shift.unpaidBreakController.text.trim(),
      'days': shift.selectedDays.toList()..sort(),
    };
  }

  TimeOfDay? _readTime(Object? value) {
    if (value is! String) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59)
      return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _selectProject(String projectId) async {
    final version = ++_projectSelectionVersion;
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedProjectId = projectId;
      _loadingProjectForm = true;
      _showRequiredErrors = false;
      _rateController.clear();
      _rateType = 'Day';
      final shift = _shifts.first;
      shift.startTime = null;
      shift.finishTime = null;
      shift.breakController.clear();
      shift.unpaidBreakController.clear();
      shift.selectedDays.clear();
      _savedForm = jsonEncode(_formData());
    });
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      final data = await RateShiftStorage.getProjectForm(userId, projectId);
      if (!mounted || version != _projectSelectionVersion || data == null)
        return;
      setState(() {
        _rateController.text = data['rate']?.toString() ?? '';
        _rateType = data['rateType'] == 'Hour' ? 'Hour' : 'Day';
        final shift = _shifts.first;
        shift.startTime = _readTime(data['startTime']);
        shift.finishTime = _readTime(data['finishTime']);
        shift.breakController.text = data['breakTime']?.toString() ?? '';
        shift.unpaidBreakController.text =
            data['unpaidBreak']?.toString() ?? '';
        shift.selectedDays.addAll(
          (data['days'] as List? ?? []).whereType<int>().where(
            (day) => day >= 0 && day < 7,
          ),
        );
        _savedForm = jsonEncode(_formData());
      });
    } catch (_) {
      if (mounted && version == _projectSelectionVersion) {
        _showMessage('Unable to load saved rate and shift.');
      }
    } finally {
      if (mounted && version == _projectSelectionVersion) {
        setState(() => _loadingProjectForm = false);
      }
    }
  }

  bool get _hasChanges {
    return _savedForm.isNotEmpty && jsonEncode(_formData()) != _savedForm;
  }

  Future<void> _handleBack() async {
    if (_saving) return;
    if (!_hasChanges) {
      _popPage();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unsaved changes'),
        content: const Text(
          'Would you like to save your changes before leaving?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'save') {
      await _saveRateAndShift();
    } else if (choice == 'cancel') {
      _popPage();
    }
  }

  void _popPage([bool? result]) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  final List<String> _weekDays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  final List<String> _fullWeekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _projectBloc = sl<ProjectBloc>();
    _myWorkBloc = sl<Myworkbloc>();
    _savedForm = jsonEncode(_formData());
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    setState(() => _projectLoadError = null);
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        setState(() => _projectLoadError = 'Sign in to load projects.');
        return;
      }
      _projectBloc.add(FetchProjectsEvent(userId));
    } catch (_) {
      if (mounted)
        setState(() => _projectLoadError = 'Could not load projects.');
    }
  }

  @override
  void dispose() {
    _projectBloc.close();
    _myWorkBloc.close();
    _rateController.dispose();
    _rateFocus.dispose();
    _projectFocus.dispose();

    for (final shift in _shifts) {
      shift.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: context.appColors.background,
        appBar: CustomAppBar(title: 'Rate & shift', onBackPressed: _handleBack),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: IgnorePointer(
                  ignoring: _saving || _loadingProjectForm,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Project'),

                        const SizedBox(height: 10),

                        KeyedSubtree(
                          key: _projectFieldKey,
                          child: _buildProjectDropdown(),
                        ),

                        const SizedBox(height: 24),

                        _buildLabel('Rate'),

                        const SizedBox(height: 10),

                        KeyedSubtree(
                          key: _rateFieldKey,
                          child: _buildRateSection(),
                        ),

                        const SizedBox(height: 24),

                        Divider(color: borderColor, thickness: 1, height: 1),

                        const SizedBox(height: 16),

                        _buildShiftHeader(),

                        const SizedBox(height: 14),

                        ...List.generate(
                          _shifts.length,
                          (index) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _buildShiftCard(_shifts[index], index),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  // ==========================================
  // COMMON LABEL
  // ==========================================

  Widget _buildLabel(String title, {double fontSize = 15}) {
    return Text(
      title,
      style: AppTextStyles.labelMedium.copyWith(
        fontSize: fontSize,
        color: textColor,
      ),
    );
  }

  // ==========================================
  // PROJECT DROPDOWN
  // ==========================================

  Widget _buildProjectDropdown() {
    return BlocConsumer<ProjectBloc, ProjectState>(
      bloc: _projectBloc,
      listener: (context, state) {
        if (!_projectPrompted &&
            state is ProjectLoaded &&
            state.projects.any(
              (project) => project.projectId.trim().isNotEmpty,
            )) {
          _projectPrompted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _selectedProjectId != null) return;
            _projectFocus.requestFocus();
            final focusContext = _projectFocus.context;
            if (focusContext != null)
              Actions.maybeInvoke(focusContext, const ActivateIntent());
          });
        }
      },
      builder: (context, state) {
        final projects = {
          if (state is ProjectLoaded)
            for (final project in state.projects)
              if (project.projectId.trim().isNotEmpty)
                project.projectId: project,
        };
        final error =
            _projectLoadError ?? (state is ProjectError ? state.message : null);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: inputColor,
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  focusNode: _projectFocus,
                  value: projects.containsKey(_selectedProjectId)
                      ? _selectedProjectId
                      : null,
                  hint: Text(
                    error != null
                        ? 'Unable to load projects'
                        : state is ProjectInitial || state is ProjectLoading
                        ? 'Loading projects...'
                        : projects.isEmpty
                        ? 'No projects available'
                        : 'Select project',
                    style: AppTextStyles.bodyMedium.copyWith(color: mutedColor),
                  ),
                  isExpanded: true,
                  dropdownColor: inputColor,
                  borderRadius: BorderRadius.circular(12),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: mutedColor,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(color: textColor),
                  items: projects.values.map((project) {
                    return DropdownMenuItem<String>(
                      value: project.projectId,
                      child: Text(
                        project.projectName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: projects.isEmpty
                      ? null
                      : (value) {
                          if (value != null) {
                            _selectProject(value);
                          }
                        },
                ),
              ),
            ),
            if (_showRequiredErrors &&
                !projects.containsKey(_selectedProjectId))
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Please select a project',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            if (error != null || (state is ProjectLoaded && projects.isEmpty))
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      error ?? 'No projects found',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: mutedColor, fontSize: 16),
                    ),
                    TextButton(
                      onPressed: _loadProjects,
                      child: const Text(
                        'Retry',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  // ==========================================
  // RATE INPUT AND HOUR / DAY
  // ==========================================

  Widget _buildRateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 5,
              child: SizedBox(
                height: 56,
                child: TextField(
                  controller: _rateController,
                  focusNode: _rateFocus,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    if (_invalidRate) {
                      setState(() => _showRequiredErrors = true);
                      return;
                    }
                    FocusScope.of(context).unfocus();
                    _selectTime(_shifts.first, isStartTime: true, guide: true);
                  },
                  onChanged: (_) {
                    if (_showRequiredErrors) setState(() {});
                  },
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  style: AppTextStyles.titleSmall.copyWith(color: textColor),
                  decoration: _inputDecoration().copyWith(
                    prefixIcon: Center(
                      widthFactor: 1,
                      child: Text(
                        CountryService.currencySymbol,
                        style: AppTextStyles.titleSmall.copyWith(
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              flex: 3,
              child: Container(
                height: 56,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildRateTypeButton('Hour')),
                    Expanded(child: _buildRateTypeButton('Day')),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_showRequiredErrors && _invalidRate)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Enter a valid rate',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildRateTypeButton(String type) {
    final bool isSelected = _rateType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _rateType = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          type,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? selectedTextColor : mutedColor,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SHIFT HEADER AND ADD BUTTON
  // ==========================================

  Widget _buildShiftHeader() {
    return _buildLabel('Shift', fontSize: 19);
  }

  // ==========================================
  // SHIFT CARD
  // ==========================================

  Widget _buildShiftCard(ShiftData shift, int index) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_shifts.length > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLabel('Shift ${index + 1}'),

                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _removeShift(index);
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 22,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
          ],

          Row(
            key: shift.timeKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildTimeField(
                  label: 'Start time',
                  time: shift.startTime,
                  error: _showRequiredErrors && shift.startTime == null
                      ? 'Select a start time'
                      : null,
                  onTap: () {
                    _selectTime(shift, isStartTime: true);
                  },
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildTimeField(
                  label: 'Finish time',
                  time: shift.finishTime,
                  error: !_showRequiredErrors
                      ? null
                      : shift.finishTime == null
                      ? 'Select a finish time'
                      : shift.startTime == shift.finishTime
                      ? 'Must differ from start time'
                      : null,
                  onTap: () {
                    _selectTime(shift, isStartTime: false);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildBreakField(
                  label: 'Break time',
                  controller: shift.breakController,
                  focusNode: shift.breakFocus,
                  onSubmitted: () => shift.unpaidBreakFocus.requestFocus(),
                  error: _showRequiredErrors
                      ? _breakError(shift, unpaid: false)
                      : null,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildBreakField(
                  label: 'Unpaid break',
                  controller: shift.unpaidBreakController,
                  focusNode: shift.unpaidBreakFocus,
                  onSubmitted: index + 1 < _shifts.length
                      ? () => _shifts[index + 1].breakFocus.requestFocus()
                      : () => shift.unpaidBreakFocus.unfocus(),
                  isLast: index + 1 == _shifts.length,
                  error: _showRequiredErrors
                      ? _breakError(shift, unpaid: true)
                      : null,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          KeyedSubtree(key: shift.daysKey, child: _buildWeekDays(shift)),
          if (_showRequiredErrors && shift.selectedDays.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Select at least one day',
                style: TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // START AND FINISH TIME INPUT
  // ==========================================

  Widget _buildTimeField({
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: 13),

        const SizedBox(height: 8),

        Material(
          color: inputColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    time == null ? 'Select time' : _formatTime(time),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: time == null ? mutedColor : textColor,
                    ),
                  ),

                  Icon(Icons.access_time_rounded, color: mutedColor, size: 21),
                ],
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // BREAK INPUT
  // ==========================================

  Widget _buildBreakField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required VoidCallback onSubmitted,
    bool isLast = false,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: 13),

        const SizedBox(height: 8),

        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: isLast
                ? TextInputAction.done
                : TextInputAction.next,
            onSubmitted: (_) => onSubmitted(),
            onChanged: (_) {
              if (_showRequiredErrors) setState(() {});
            },
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            decoration: _inputDecoration().copyWith(
              suffixText: 'min',
              suffixStyle: AppTextStyles.labelSmall.copyWith(color: mutedColor),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // WEEK DAY SELECTION
  // ==========================================

  Widget _buildWeekDays(ShiftData shift) {
    return Row(
      children: List.generate(_weekDays.length, (index) {
        final bool selected = shift.selectedDays.contains(index);
        final bool disabled = _shifts.any(
          (other) =>
              !identical(other, shift) && other.selectedDays.contains(index),
        );

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 6 ? 0 : 5),
            child: Semantics(
              button: true,
              enabled: !disabled,
              selected: selected,
              label: _fullWeekDays[index],
              child: GestureDetector(
                onTap: disabled
                    ? null
                    : () {
                        setState(() {
                          if (selected) {
                            shift.selectedDays.remove(index);
                          } else {
                            shift.selectedDays.add(index);
                          }
                        });
                      },
                child: AnimatedOpacity(
                  opacity: disabled ? 0.35 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 43,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? primaryColor : inputColor,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected ? primaryColor : borderColor,
                      ),
                    ),
                    child: Text(
                      _weekDays[index],
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? selectedTextColor : mutedColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ==========================================
  // TIME PICKER
  // ==========================================

  Future<void> _selectTime(
    ShiftData shift, {
    required bool isStartTime,
    bool guide = false,
  }) async {
    final initialTime =
        (isStartTime ? shift.startTime : shift.finishTime) ?? TimeOfDay.now();
    var hour = initialTime.hour;
    var minute = initialTime.minute;
    final hourController = FixedExtentScrollController(initialItem: hour);
    final minuteController = FixedExtentScrollController(initialItem: minute);
    final navigator = Navigator.of(context, rootNavigator: true);
    TimeOfDay? picked;
    try {
      final route = DialogRoute<TimeOfDay>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Widget wheel(
              FixedExtentScrollController controller,
              int count,
              int selected,
              ValueChanged<int> onChanged,
            ) => Expanded(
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
                        wheel(
                          hourController,
                          24,
                          hour,
                          (value) => setDialogState(() => hour = value),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            ':',
                            style: AppTextStyles.headingMedium.copyWith(
                              color: context.foregroundColor(
                                AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        wheel(
                          minuteController,
                          60,
                          minute,
                          (value) => setDialogState(() => minute = value),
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
                              style: AppTextStyles.labelSmall.copyWith(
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
                              style: AppTextStyles.labelSmall.copyWith(
                                color: context.mutedColor(
                                  AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: context.mutedColor(AppColors.textSecondary),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    TimeOfDay(hour: hour, minute: minute),
                  ),
                  child: Text(
                    'OK',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: context.appColors.primary,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
      picked = await navigator.push(route);
      await route.completed;
    } finally {
      hourController.dispose();
      minuteController.dispose();
    }

    final confirmedTime = picked;
    if (confirmedTime != null && mounted) {
      setState(() {
        if (isStartTime) {
          shift.startTime = confirmedTime;
        } else {
          shift.finishTime = confirmedTime;
        }
      });
      if (guide && _shifts.contains(shift)) {
        if (isStartTime) {
          await _selectTime(shift, isStartTime: false, guide: true);
        } else {
          shift.breakFocus.requestFocus();
        }
      }
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _formatApiTime(TimeOfDay time) {
    final hour = (time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod)
        .toString()
        .padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${time.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  // ==========================================
  // COMMON INPUT DECORATION
  // ==========================================

  InputDecoration _inputDecoration() {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: inputColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 1.3),
      ),
    );
  }

  // ==========================================
  // REMOVE SHIFT
  // ==========================================

  void _removeShift(int index) {
    if (_shifts.length <= 1) return;

    final removedShift = _shifts[index];

    setState(() {
      _shifts.removeAt(index);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      removedShift.dispose();
    });
  }

  // ==========================================
  // BOTTOM SAVE BUTTON
  // ==========================================

  Widget _buildSaveButton() {
    return Container(
      color: context.appColors.background,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      width: double.infinity,
      child: SizedBox(
        height: 54,
        child: ElevatedButton(
          onPressed: _saving || _loadingProjectForm
              ? null
              : () => _saveRateAndShift(),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: selectedTextColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Text(
            'Save',
            style: AppTextStyles.buttonMedium.copyWith(
              color: selectedTextColor,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // VALIDATION AND SAVE
  // ==========================================

  Future<void> _saveRateAndShift() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final state = _projectBloc.state;
    final Iterable<ProjectEntity> matches = state is ProjectLoaded
        ? state.projects.where(
            (project) => project.projectId == _selectedProjectId,
          )
        : const <ProjectEntity>[];
    final hasInvalidShift = _shifts.any(
      (shift) =>
          shift.selectedDays.isEmpty ||
          shift.startTime == null ||
          shift.finishTime == null ||
          shift.startTime == shift.finishTime ||
          _breakError(shift, unpaid: false) != null ||
          _breakError(shift, unpaid: true) != null,
    );
    if (matches.isEmpty || _invalidRate || hasInvalidShift) {
      setState(() => _showRequiredErrors = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (matches.isEmpty) {
          _showField(_projectFieldKey);
        } else if (_invalidRate) {
          _showField(_rateFieldKey, focus: _rateFocus);
        } else {
          for (final shift in _shifts) {
            if (shift.startTime == null ||
                shift.finishTime == null ||
                shift.startTime == shift.finishTime) {
              _showField(shift.timeKey);
              break;
            }
            if (_breakError(shift, unpaid: false) != null) {
              shift.breakFocus.requestFocus();
              break;
            }
            if (_breakError(shift, unpaid: true) != null) {
              shift.unpaidBreakFocus.requestFocus();
              break;
            }
            if (shift.selectedDays.isEmpty) {
              _showField(shift.daysKey);
              break;
            }
          }
        }
      });
      return;
    }
    final selectedProject = matches.first.projectName;
    final selectedProjectId = matches.first.projectId;
    final rateType = _rateType;

    final rate = double.parse(_rateController.text.trim());

    final apiShifts = _shifts.map((shift) {
      final days = shift.selectedDays.toList()..sort();
      return {
        'start_time': _formatApiTime(shift.startTime!),
        'end_time': _formatApiTime(shift.finishTime!),
        'break_time': (int.tryParse(shift.breakController.text) ?? 0)
            .toString(),
        'unpaid_break_time':
            (int.tryParse(shift.unpaidBreakController.text) ?? 0).toString(),
        'days': days.map((day) => _fullWeekDays[day]).join(','),
      };
    }).toList();

    final Map<String, dynamic> payload = {
      'project': selectedProject,
      'rate': rate,
      'rateType': rateType,
      'updatedAt': DateTime.now().toIso8601String(),

      'shifts': _shifts.map((shift) {
        final sortedDays = shift.selectedDays.toList()..sort();

        return {
          'startTime': _formatTime(shift.startTime!),
          'finishTime': _formatTime(shift.finishTime!),

          'breakTime': int.tryParse(shift.breakController.text) ?? 0,

          'unpaidBreak': int.tryParse(shift.unpaidBreakController.text) ?? 0,

          'days': sortedDays.map((index) => _weekDays[index]).toList(),
        };
      }).toList(),
    };

    setState(() => _saving = true);
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        _showMessage('Sign in to save rate and shift');
        return;
      }
      final result = _myWorkBloc.stream.firstWhere(
        (state) =>
            state.status == Myworkstatus.success ||
            state.status == Myworkstatus.failure,
      );
      _myWorkBloc.add(
        StoreMyWorkEvent(
          jsonData: {
            'login_user_id': userId,
            'project_id': selectedProjectId,
            'shift_arr': jsonEncode(apiShifts),
            'rate': rate.toString(),
            'day_type': rateType,
          },
        ),
      );
      final response = await result;
      if (!mounted) return;
      if (response.status == Myworkstatus.failure) {
        _showMessage(response.errorMessage ?? 'Unable to save rate and shift');
        return;
      }

      var cacheFailed = false;
      try {
        await RateShiftStorage.saveProjectForm(
          userId,
          selectedProjectId,
          _formData(),
        );
        final existing = await RateShiftStorage.getProjectRateShift(
          selectedProject,
        );
        payload['effectiveFrom'] =
            existing?['effectiveFrom'] ?? DateTime.now().toIso8601String();
        await RateShiftStorage.saveRateShift(payload);
      } catch (_) {
        cacheFailed = true;
      }

      if (!mounted) return;

      if (cacheFailed) {
        _showMessage(
          'Rate and shift saved, but the local earnings cache could not be updated.',
        );
      }
      _popPage(true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Unable to save rate and shift');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showField(GlobalKey key, {FocusNode? focus}) {
    final fieldContext = key.currentContext;
    if (fieldContext != null) {
      Scrollable.ensureVisible(
        fieldContext,
        duration: const Duration(milliseconds: 250),
        alignment: 0.2,
      );
    }
    focus?.requestFocus();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(color: selectedTextColor),
          ),
          backgroundColor: primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

// ==========================================
// SHIFT DATA MODEL
// ==========================================

class ShiftData {
  ShiftData({Set<int>? initialDays}) : selectedDays = {...?initialDays};
  TimeOfDay? startTime;

  TimeOfDay? finishTime;

  final TextEditingController breakController = TextEditingController();

  final TextEditingController unpaidBreakController = TextEditingController();
  final FocusNode breakFocus = FocusNode();
  final FocusNode unpaidBreakFocus = FocusNode();
  final GlobalKey timeKey = GlobalKey();
  final GlobalKey daysKey = GlobalKey();

  final Set<int> selectedDays;

  void dispose() {
    breakController.dispose();
    unpaidBreakController.dispose();
    breakFocus.dispose();
    unpaidBreakFocus.dispose();
  }
}











/*



import 'dart:convert';

import 'package:dropline/features/myMoney/presentation/pages/rate_shift_storage.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkbloc.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkevent.dart';
import 'package:dropline/features/myMoney/presentation/bloc/myworkstate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/features/me/presentation/bloc/project_bloc.dart';
import 'package:dropline/features/me/presentation/bloc/project_event.dart';
import 'package:dropline/features/me/presentation/bloc/project_state.dart';
import 'package:dropline/features/me/domain/entities/project_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RateShiftPage extends StatefulWidget {
  const RateShiftPage({super.key});

  @override
  State<RateShiftPage> createState() => _RateShiftPageState();
}

class _RateShiftPageState extends State<RateShiftPage> {
  Color get primaryColor => context.appColors.primary;
  Color get textColor => context.appColors.textPrimary;
  Color get borderColor => context.appColors.border;
  Color get cardColor => context.appColors.cardBackground;
  Color get inputColor => context.appColors.inputBackground;
  Color get mutedColor => context.appColors.textSecondary;
  Color get selectedTextColor => context.appColors.buttonText;

  final TextEditingController _rateController = TextEditingController();
  final FocusNode _rateFocus = FocusNode();
  final FocusNode _projectFocus = FocusNode();
  bool _projectPrompted = false;
  final GlobalKey _projectFieldKey = GlobalKey();
  final GlobalKey _rateFieldKey = GlobalKey();

  late final ProjectBloc _projectBloc;
  late final Myworkbloc _myWorkBloc;
  bool _saving = false;
  bool _allowPop = false;
  bool _showRequiredErrors = false;
  bool get _invalidRate {
    final rate = double.tryParse(_rateController.text.trim());
    return rate == null || !rate.isFinite;
  }

  String? _breakError(ShiftData shift, {required bool unpaid}) {
    final value = int.tryParse(
      (unpaid ? shift.unpaidBreakController : shift.breakController).text
          .trim(),
    );
    if (value == null)
      return 'Enter ${unpaid ? 'unpaid break' : 'break time'} (0 if none)';
    final startTime = shift.startTime;
    final finishTime = shift.finishTime;
    if (startTime != null && finishTime != null) {
      final start = startTime.hour * 60 + startTime.minute;
      final end = finishTime.hour * 60 + finishTime.minute;
      final duration = (end - start + 1440) % 1440;
      if (!unpaid && duration > 0 && value > duration) {
        return 'Exceeds shift duration';
      }
    }
    final breakTime = int.tryParse(shift.breakController.text.trim());
    if (unpaid && breakTime != null && value > breakTime)
      return 'Exceeds break time';
    return null;
  }

  String? _selectedProjectId;
  String? _projectLoadError;
  String _rateType = 'Day';

  final List<ShiftData> _shifts = [
    ShiftData(initialDays: {0, 1, 2, 3, 4}),
  ];

  bool get _hasChanges {
    if (_selectedProjectId != null ||
        _rateController.text.trim().isNotEmpty ||
        _rateType != 'Day' ||
        _shifts.length != 1)
      return true;
    final shift = _shifts.first;
    return shift.startTime != null ||
        shift.finishTime != null ||
        shift.breakController.text.isNotEmpty ||
        shift.unpaidBreakController.text.isNotEmpty ||
        shift.selectedDays.length != 5 ||
        !shift.selectedDays.containsAll({0, 1, 2, 3, 4});
  }

  Future<void> _handleBack() async {
    if (_saving) return;
    if (!_hasChanges) {
      _popPage();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unsaved changes'),
        content: const Text(
          'Would you like to save your changes before leaving?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'save') {
      await _saveRateAndShift();
    } else if (choice == 'cancel') {
      _popPage();
    }
  }

  void _popPage([bool? result]) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  final List<String> _weekDays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  final List<String> _fullWeekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _projectBloc = sl<ProjectBloc>();
    _myWorkBloc = sl<Myworkbloc>();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    setState(() => _projectLoadError = null);
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        setState(() => _projectLoadError = 'Sign in to load projects.');
        return;
      }
      _projectBloc.add(FetchProjectsEvent(userId));
    } catch (_) {
      if (mounted)
        setState(() => _projectLoadError = 'Could not load projects.');
    }
  }

  @override
  void dispose() {
    _projectBloc.close();
    _myWorkBloc.close();
    _rateController.dispose();
    _rateFocus.dispose();
    _projectFocus.dispose();

    for (final shift in _shifts) {
      shift.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: context.appColors.background,
        appBar: CustomAppBar(title: 'Rate & shift', onBackPressed: _handleBack),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel('Project'),

                      const SizedBox(height: 10),

                      KeyedSubtree(
                        key: _projectFieldKey,
                        child: _buildProjectDropdown(),
                      ),

                      const SizedBox(height: 24),

                      _buildLabel('Rate'),

                      const SizedBox(height: 10),

                      KeyedSubtree(
                        key: _rateFieldKey,
                        child: _buildRateSection(),
                      ),

                      const SizedBox(height: 24),

                      Divider(color: borderColor, thickness: 1, height: 1),

                      const SizedBox(height: 16),

                      _buildShiftHeader(),

                      const SizedBox(height: 14),

                      ...List.generate(
                        _shifts.length,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildShiftCard(_shifts[index], index),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  // ==========================================
  // COMMON LABEL
  // ==========================================

  Widget _buildLabel(String title, {double fontSize = 15}) {
    return Text(
      title,
      style: AppTextStyles.labelMedium.copyWith(
        fontSize: fontSize,
        color: textColor,
      ),
    );
  }

  // ==========================================
  // PROJECT DROPDOWN
  // ==========================================

  Widget _buildProjectDropdown() {
    return BlocConsumer<ProjectBloc, ProjectState>(
      bloc: _projectBloc,
      listener: (context, state) {
        if (!_projectPrompted && state is ProjectLoaded &&
            state.projects.any((project) => project.projectId.trim().isNotEmpty)) {
          _projectPrompted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _selectedProjectId != null) return;
            _projectFocus.requestFocus();
            final focusContext = _projectFocus.context;
            if (focusContext != null) Actions.maybeInvoke(focusContext, const ActivateIntent());
          });
        }
      },
      builder: (context, state) {
        final projects = {
          if (state is ProjectLoaded)
            for (final project in state.projects)
              if (project.projectId.trim().isNotEmpty)
                project.projectId: project,
        };
        final error =
            _projectLoadError ?? (state is ProjectError ? state.message : null);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: inputColor,
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  focusNode: _projectFocus,
                  value: projects.containsKey(_selectedProjectId)
                      ? _selectedProjectId
                      : null,
                  hint: Text(
                    error != null
                        ? 'Unable to load projects'
                        : state is ProjectInitial || state is ProjectLoading
                        ? 'Loading projects...'
                        : projects.isEmpty
                        ? 'No projects available'
                        : 'Select project',
                    style: AppTextStyles.bodyMedium.copyWith(color: mutedColor),
                  ),
                  isExpanded: true,
                  dropdownColor: inputColor,
                  borderRadius: BorderRadius.circular(12),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: mutedColor,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(color: textColor),
                  items: projects.values.map((project) {
                    return DropdownMenuItem<String>(
                      value: project.projectId,
                      child: Text(
                        project.projectName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: projects.isEmpty
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _selectedProjectId = value;
                            });
                            _rateFocus.requestFocus();
                          }
                        },
                ),
              ),
            ),
            if (_showRequiredErrors &&
                !projects.containsKey(_selectedProjectId))
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Please select a project',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            if (error != null || (state is ProjectLoaded && projects.isEmpty))
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      error ?? 'No projects found',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: mutedColor, fontSize: 16),
                    ),
                    TextButton(
                      onPressed: _loadProjects,
                      child: const Text(
                        'Retry',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  // ==========================================
  // RATE INPUT AND HOUR / DAY
  // ==========================================

  Widget _buildRateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 5,
              child: SizedBox(
                height: 56,
                child: TextField(
                  controller: _rateController,
                  focusNode: _rateFocus,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    if (_invalidRate) {
                      setState(() => _showRequiredErrors = true);
                      return;
                    }
                    FocusScope.of(context).unfocus();
                    _selectTime(_shifts.first, isStartTime: true, guide: true);
                  },
                  onChanged: (_) {
                    if (_showRequiredErrors) setState(() {});
                  },
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  style: AppTextStyles.titleSmall.copyWith(color: textColor),
                  decoration: _inputDecoration().copyWith(
                    prefixIcon: Center(
                      widthFactor: 1,
                      child: Text(
                        CountryService.currencySymbol,
                        style: AppTextStyles.titleSmall.copyWith(
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              flex: 3,
              child: Container(
                height: 56,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildRateTypeButton('Hour')),
                    Expanded(child: _buildRateTypeButton('Day')),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_showRequiredErrors && _invalidRate)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Enter a valid rate',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildRateTypeButton(String type) {
    final bool isSelected = _rateType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _rateType = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          type,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? selectedTextColor : mutedColor,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SHIFT HEADER AND ADD BUTTON
  // ==========================================

  Widget _buildShiftHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildLabel('Shift', fontSize: 19),

        Material(
          color: context.selectedColor(AppColors.surface),
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () {
              setState(() {
                _shifts.add(ShiftData());
              });
            },
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(Icons.add_rounded, color: primaryColor, size: 25),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SHIFT CARD
  // ==========================================

  Widget _buildShiftCard(ShiftData shift, int index) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_shifts.length > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLabel('Shift ${index + 1}'),

                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _removeShift(index);
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 22,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
          ],

          Row(
            key: shift.timeKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildTimeField(
                  label: 'Start time',
                  time: shift.startTime,
                  error: _showRequiredErrors && shift.startTime == null
                      ? 'Select a start time'
                      : null,
                  onTap: () {
                    _selectTime(shift, isStartTime: true);
                  },
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildTimeField(
                  label: 'Finish time',
                  time: shift.finishTime,
                  error: !_showRequiredErrors
                      ? null
                      : shift.finishTime == null
                      ? 'Select a finish time'
                      : shift.startTime == shift.finishTime
                      ? 'Must differ from start time'
                      : null,
                  onTap: () {
                    _selectTime(shift, isStartTime: false);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildBreakField(
                  label: 'Break time',
                  controller: shift.breakController,
                  focusNode: shift.breakFocus,
                  onSubmitted: () => shift.unpaidBreakFocus.requestFocus(),
                  error: _showRequiredErrors
                      ? _breakError(shift, unpaid: false)
                      : null,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildBreakField(
                  label: 'Unpaid break',
                  controller: shift.unpaidBreakController,
                  focusNode: shift.unpaidBreakFocus,
                  onSubmitted: index + 1 < _shifts.length
                      ? () => _shifts[index + 1].breakFocus.requestFocus()
                      : () => shift.unpaidBreakFocus.unfocus(),
                  isLast: index + 1 == _shifts.length,
                  error: _showRequiredErrors
                      ? _breakError(shift, unpaid: true)
                      : null,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          KeyedSubtree(key: shift.daysKey, child: _buildWeekDays(shift)),
          if (_showRequiredErrors && shift.selectedDays.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Select at least one day',
                style: TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // START AND FINISH TIME INPUT
  // ==========================================

  Widget _buildTimeField({
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: 13),

        const SizedBox(height: 8),

        Material(
          color: inputColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    time == null ? 'Select time' : _formatTime(time),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: time == null ? mutedColor : textColor,
                    ),
                  ),

                  Icon(Icons.access_time_rounded, color: mutedColor, size: 21),
                ],
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(error, style: TextStyle(color: AppColors.error, fontSize: 12)),
          ),
      ],
    );
  }

  // ==========================================
  // BREAK INPUT
  // ==========================================

  Widget _buildBreakField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required VoidCallback onSubmitted,
    bool isLast = false,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: 13),

        const SizedBox(height: 8),

        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: isLast
                ? TextInputAction.done
                : TextInputAction.next,
            onSubmitted: (_) => onSubmitted(),
            onChanged: (_) {
              if (_showRequiredErrors) setState(() {});
            },
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            decoration: _inputDecoration().copyWith(
              suffixText: 'min',
              suffixStyle: AppTextStyles.labelSmall.copyWith(color: mutedColor),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // WEEK DAY SELECTION
  // ==========================================

  Widget _buildWeekDays(ShiftData shift) {
    return Row(
      children: List.generate(_weekDays.length, (index) {
        final bool selected = shift.selectedDays.contains(index);
        final bool disabled = _shifts.any(
          (other) =>
              !identical(other, shift) && other.selectedDays.contains(index),
        );

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 6 ? 0 : 5),
            child: Semantics(
              button: true,
              enabled: !disabled,
              selected: selected,
              label: _fullWeekDays[index],
              child: GestureDetector(
                onTap: disabled
                    ? null
                    : () {
                        setState(() {
                          if (selected) {
                            shift.selectedDays.remove(index);
                          } else {
                            shift.selectedDays.add(index);
                          }
                        });
                      },
                child: AnimatedOpacity(
                  opacity: disabled ? 0.35 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 43,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? primaryColor : inputColor,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected ? primaryColor : borderColor,
                      ),
                    ),
                    child: Text(
                      _weekDays[index],
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? selectedTextColor : mutedColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ==========================================
  // TIME PICKER
  // ==========================================

  Future<void> _selectTime(ShiftData shift, {required bool isStartTime, bool guide = false}) async {
    final initialTime =
        (isStartTime ? shift.startTime : shift.finishTime) ?? TimeOfDay.now();
    var hour = initialTime.hour;
    var minute = initialTime.minute;
    final hourController = FixedExtentScrollController(initialItem: hour);
    final minuteController = FixedExtentScrollController(initialItem: minute);
    final navigator = Navigator.of(context, rootNavigator: true);
    TimeOfDay? picked;
    try {
      final route = DialogRoute<TimeOfDay>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Widget wheel(
              FixedExtentScrollController controller,
              int count,
              int selected,
              ValueChanged<int> onChanged,
            ) => Expanded(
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
                        wheel(
                          hourController,
                          24,
                          hour,
                          (value) => setDialogState(() => hour = value),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            ':',
                            style: AppTextStyles.headingMedium.copyWith(
                              color: context.foregroundColor(
                                AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        wheel(
                          minuteController,
                          60,
                          minute,
                          (value) => setDialogState(() => minute = value),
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
                              style: AppTextStyles.labelSmall.copyWith(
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
                              style: AppTextStyles.labelSmall.copyWith(
                                color: context.mutedColor(
                                  AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: context.mutedColor(AppColors.textSecondary),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    TimeOfDay(hour: hour, minute: minute),
                  ),
                  child: Text(
                    'OK',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: context.appColors.primary,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
      picked = await navigator.push(route);
      await route.completed;
    } finally {
      hourController.dispose();
      minuteController.dispose();
    }

    final confirmedTime = picked;
    if (confirmedTime != null && mounted) {
      setState(() {
        if (isStartTime) {
          shift.startTime = confirmedTime;
        } else {
          shift.finishTime = confirmedTime;
        }
      });
      if (guide && _shifts.contains(shift)) {
        if (isStartTime) {
          await _selectTime(shift, isStartTime: false, guide: true);
        } else {
          shift.breakFocus.requestFocus();
        }
      }
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _formatApiTime(TimeOfDay time) {
    final hour = (time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod)
        .toString()
        .padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${time.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  // ==========================================
  // COMMON INPUT DECORATION
  // ==========================================

  InputDecoration _inputDecoration() {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: inputColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 1.3),
      ),
    );
  }

  // ==========================================
  // REMOVE SHIFT
  // ==========================================

  void _removeShift(int index) {
    if (_shifts.length <= 1) return;

    final removedShift = _shifts[index];

    setState(() {
      _shifts.removeAt(index);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      removedShift.dispose();
    });
  }

  // ==========================================
  // BOTTOM SAVE BUTTON
  // ==========================================

  Widget _buildSaveButton() {
    return Container(
      color: context.appColors.background,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      width: double.infinity,
      child: SizedBox(
        height: 54,
        child: ElevatedButton(
          onPressed: _saving ? null : () => _saveRateAndShift(),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: selectedTextColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Text(
            'Save',
            style: AppTextStyles.buttonMedium.copyWith(
              color: selectedTextColor,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // VALIDATION AND SAVE
  // ==========================================

  Future<void> _saveRateAndShift() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final state = _projectBloc.state;
    final Iterable<ProjectEntity> matches = state is ProjectLoaded
        ? state.projects.where(
            (project) => project.projectId == _selectedProjectId,
          )
        : const <ProjectEntity>[];
    final hasInvalidShift = _shifts.any(
      (shift) =>
          shift.selectedDays.isEmpty ||
          shift.startTime == null ||
          shift.finishTime == null ||
          shift.startTime == shift.finishTime ||
          _breakError(shift, unpaid: false) != null ||
          _breakError(shift, unpaid: true) != null,
    );
    if (matches.isEmpty || _invalidRate || hasInvalidShift) {
      setState(() => _showRequiredErrors = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (matches.isEmpty) {
          _showField(_projectFieldKey);
        } else if (_invalidRate) {
          _showField(_rateFieldKey, focus: _rateFocus);
        } else {
          for (final shift in _shifts) {
            if (shift.startTime == null ||
                shift.finishTime == null ||
                shift.startTime == shift.finishTime) {
              _showField(shift.timeKey);
              break;
            }
            if (_breakError(shift, unpaid: false) != null) {
              shift.breakFocus.requestFocus();
              break;
            }
            if (_breakError(shift, unpaid: true) != null) {
              shift.unpaidBreakFocus.requestFocus();
              break;
            }
            if (shift.selectedDays.isEmpty) {
              _showField(shift.daysKey);
              break;
            }
          }
        }
      });
      return;
    }
    final selectedProject = matches.first.projectName;
    final selectedProjectId = matches.first.projectId;
    final rateType = _rateType;

    final rate = double.parse(_rateController.text.trim());

    final apiShifts = _shifts.map((shift) {
      final days = shift.selectedDays.toList()..sort();
      return {
        'start_time': _formatApiTime(shift.startTime!),
        'end_time': _formatApiTime(shift.finishTime!),
        'break_time': (int.tryParse(shift.breakController.text) ?? 0)
            .toString(),
        'unpaid_break_time':
            (int.tryParse(shift.unpaidBreakController.text) ?? 0).toString(),
        'days': days.map((day) => _fullWeekDays[day]).join(','),
      };
    }).toList();

    final Map<String, dynamic> payload = {
      'project': selectedProject,
      'rate': rate,
      'rateType': rateType,
      'updatedAt': DateTime.now().toIso8601String(),

      'shifts': _shifts.map((shift) {
        final sortedDays = shift.selectedDays.toList()..sort();

        return {
          'startTime': _formatTime(shift.startTime!),
          'finishTime': _formatTime(shift.finishTime!),

          'breakTime': int.tryParse(shift.breakController.text) ?? 0,

          'unpaidBreak': int.tryParse(shift.unpaidBreakController.text) ?? 0,

          'days': sortedDays.map((index) => _weekDays[index]).toList(),
        };
      }).toList(),
    };

    setState(() => _saving = true);
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        _showMessage('Sign in to save rate and shift');
        return;
      }
      final result = _myWorkBloc.stream.firstWhere(
        (state) =>
            state.status == Myworkstatus.success ||
            state.status == Myworkstatus.failure,
      );
      _myWorkBloc.add(
        StoreMyWorkEvent(
          jsonData: {
            'login_user_id': userId,
            'project_id': selectedProjectId,
            'shift_arr': jsonEncode(apiShifts),
            'rate': rate.toString(),
            'day_type': rateType,
          },
        ),
      );
      final response = await result;
      if (!mounted) return;
      if (response.status == Myworkstatus.failure) {
        _showMessage(response.errorMessage ?? 'Unable to save rate and shift');
        return;
      }

      var cacheFailed = false;
      try {
        final existing = await RateShiftStorage.getProjectRateShift(
          selectedProject,
        );
        payload['effectiveFrom'] =
            existing?['effectiveFrom'] ?? DateTime.now().toIso8601String();
        await RateShiftStorage.saveRateShift(payload);
      } catch (_) {
        cacheFailed = true;
      }

      if (!mounted) return;

      if (cacheFailed) {
        _showMessage(
          'Rate and shift saved, but the local earnings cache could not be updated.',
        );
      }
      _popPage(true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Unable to save rate and shift');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showField(GlobalKey key, {FocusNode? focus}) {
    final fieldContext = key.currentContext;
    if (fieldContext != null) {
      Scrollable.ensureVisible(
        fieldContext,
        duration: const Duration(milliseconds: 250),
        alignment: 0.2,
      );
    }
    focus?.requestFocus();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(color: selectedTextColor),
          ),
          backgroundColor: primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

// ==========================================
// SHIFT DATA MODEL
// ==========================================

class ShiftData {
  ShiftData({Set<int>? initialDays}) : selectedDays = {...?initialDays};
  TimeOfDay? startTime;

  TimeOfDay? finishTime;

  final TextEditingController breakController = TextEditingController();

  final TextEditingController unpaidBreakController = TextEditingController();
  final FocusNode breakFocus = FocusNode();
  final FocusNode unpaidBreakFocus = FocusNode();
  final GlobalKey timeKey = GlobalKey();
  final GlobalKey daysKey = GlobalKey();

  final Set<int> selectedDays;

  void dispose() {
    breakController.dispose();
    unpaidBreakController.dispose();
    breakFocus.dispose();
    unpaidBreakFocus.dispose();
  }
}


*/