import 'package:dropline/features/myMoney/presentation/pages/rate_shift_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';

class RateShiftPage extends StatefulWidget {
  const RateShiftPage({super.key});

  @override
  State<RateShiftPage> createState() => _RateShiftPageState();
}

class _RateShiftPageState extends State<RateShiftPage> {
  Color get primaryColor => context.accentColor(AppColors.primary);
  Color get textColor => context.foregroundColor(AppColors.textPrimary);
  Color get borderColor => context.borderColor(AppColors.border);
  Color get cardColor => context.surfaceColor(AppColors.cardBackground);
  Color get inputColor => context.surfaceColor(AppColors.inputBackground);
  Color get mutedColor => context.mutedColor(AppColors.textSecondary);
  Color get selectedTextColor =>
      WhiteAppTheme.isEnabled(context) ? Colors.white : AppColors.primaryText;

  final TextEditingController _rateController = TextEditingController(
    text: '0',
  );

  final List<String> _projects = [
    'Home renovation',
    'Office renovation',
    'Building project',
  ];

  String _selectedProject = 'Home renovation';
  String _rateType = 'Day';

  final List<ShiftData> _shifts = [ShiftData()];

  final List<String> _weekDays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  @override
  void dispose() {
    _rateController.dispose();

    for (final shift in _shifts) {
      shift.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(AppColors.background),
      appBar: const CustomAppBar(title: 'Rate & shift'),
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

                    _buildProjectDropdown(),

                    const SizedBox(height: 24),

                    _buildLabel('Rate'),

                    const SizedBox(height: 10),

                    _buildRateSection(),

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
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: inputColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedProject,
          isExpanded: true,
          dropdownColor: inputColor,
          borderRadius: BorderRadius.circular(12),
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: mutedColor),
          style: AppTextStyles.bodyMedium.copyWith(color: textColor),
          items: _projects.map((project) {
            return DropdownMenuItem<String>(
              value: project,
              child: Text(project),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedProject = value;
              });
            }
          },
        ),
      ),
    );
  }

  // ==========================================
  // RATE INPUT AND HOUR / DAY
  // ==========================================

  Widget _buildRateSection() {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: SizedBox(
            height: 56,
            child: TextField(
              controller: _rateController,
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
                    '₹',
                    style: AppTextStyles.titleSmall.copyWith(color: textColor),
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
            children: [
              Expanded(
                child: _buildTimeField(
                  label: 'Start time',
                  time: shift.startTime,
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
                  onTap: () {
                    _selectTime(shift, isStartTime: false);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _buildBreakField(
                  label: 'Break time',
                  controller: shift.breakController,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildBreakField(
                  label: 'Unpaid break',
                  controller: shift.unpaidBreakController,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildWeekDays(shift),
        ],
      ),
    );
  }

  // ==========================================
  // START AND FINISH TIME INPUT
  // ==========================================

  Widget _buildTimeField({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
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
                    _formatTime(time),
                    style: AppTextStyles.bodyMedium.copyWith(color: textColor),
                  ),

                  Icon(Icons.access_time_rounded, color: mutedColor, size: 21),
                ],
              ),
            ),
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
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            decoration: _inputDecoration().copyWith(
              suffixText: 'min',
              suffixStyle: AppTextStyles.labelSmall.copyWith(color: mutedColor),
            ),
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

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 6 ? 0 : 5),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (selected) {
                    shift.selectedDays.remove(index);
                  } else {
                    shift.selectedDays.add(index);
                  }
                });
              },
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
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? selectedTextColor : mutedColor,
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

  Future<void> _selectTime(ShiftData shift, {required bool isStartTime}) async {
    final initialTime = isStartTime ? shift.startTime : shift.finishTime;
    var hour = initialTime.hour;
    var minute = initialTime.minute;
    final hourController = FixedExtentScrollController(initialItem: hour);
    final minuteController = FixedExtentScrollController(initialItem: minute);
    TimeOfDay? picked;
    try {
      picked = await showDialog<TimeOfDay>(
        context: context,
        builder: (dialogContext) {
          Widget wheel(
            FixedExtentScrollController controller,
            int count,
            ValueChanged<int> onChanged,
          ) => Expanded(
            child: Container(
              height: 112,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: inputColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListWheelScrollView.useDelegate(
                controller: controller,
                itemExtent: 32,
                diameterRatio: 2,
                useMagnifier: true,
                magnification: 1.1,
                overAndUnderCenterOpacity: 0.6,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: onChanged,
                childDelegate: ListWheelChildLoopingListDelegate(
                  children: List.generate(
                    count,
                    (value) => Center(
                      child: Text(
                        value.toString().padLeft(2, '0'),
                        style: AppTextStyles.headingSmall.copyWith(
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          return AlertDialog(
            backgroundColor: cardColor,
            title: Text(
              'Select Time',
              style: AppTextStyles.titleSmall.copyWith(color: textColor),
            ),
            content: SizedBox(
              width: 264,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      wheel(hourController, 24, (value) => hour = value),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          ':',
                          style: AppTextStyles.headingMedium.copyWith(
                            color: textColor,
                          ),
                        ),
                      ),
                      wheel(minuteController, 60, (value) => minute = value),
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
                              color: mutedColor,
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
                              color: mutedColor,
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
                    color: primaryColor,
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
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          );
        },
      );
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
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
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
      color: context.backgroundColor(AppColors.background),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      width: double.infinity,
      child: SizedBox(
        height: 54,
        child: ElevatedButton(
          onPressed: _saveRateAndShift,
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
    FocusScope.of(context).unfocus();

    final rate = double.tryParse(_rateController.text.trim());

    if (rate == null || !rate.isFinite || rate <= 0) {
      _showMessage('Please enter a valid rate');
      return;
    }

    for (int i = 0; i < _shifts.length; i++) {
      final shift = _shifts[i];

      if (shift.selectedDays.isEmpty) {
        _showMessage('Please select days for Shift ${i + 1}');
        return;
      }

      final startMinutes = shift.startTime.hour * 60 + shift.startTime.minute;

      final finishMinutes =
          shift.finishTime.hour * 60 + shift.finishTime.minute;

      if (startMinutes == finishMinutes) {
        _showMessage('Start and finish time cannot be the same');
        return;
      }

      final duration = finishMinutes > startMinutes
          ? finishMinutes - startMinutes
          : 1440 - startMinutes + finishMinutes;

      final breakTime = int.tryParse(shift.breakController.text) ?? 0;

      final unpaidBreak = int.tryParse(shift.unpaidBreakController.text) ?? 0;

      if (breakTime > duration || unpaidBreak > breakTime) {
        _showMessage('Please enter valid break details for Shift ${i + 1}');
        return;
      }
    }

    final existing = await RateShiftStorage.getProjectRateShift(
      _selectedProject,
    );

    final Map<String, dynamic> payload = {
      'project': _selectedProject,
      'rate': rate,
      'rateType': _rateType,
      'effectiveFrom':
          existing?['effectiveFrom'] ?? DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),

      'shifts': _shifts.map((shift) {
        final sortedDays = shift.selectedDays.toList()..sort();

        return {
          'startTime': _formatTime(shift.startTime),
          'finishTime': _formatTime(shift.finishTime),

          'breakTime': int.tryParse(shift.breakController.text) ?? 0,

          'unpaidBreak': int.tryParse(shift.unpaidBreakController.text) ?? 0,

          'days': sortedDays.map((index) => _weekDays[index]).toList(),
        };
      }).toList(),
    };

    try {
      await RateShiftStorage.saveRateShift(payload);

      debugPrint('========= RATE & SHIFT =========');
      debugPrint(payload.toString());
      debugPrint('================================');

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Icon(
              Icons.check_circle_rounded,
              color: primaryColor,
              size: 60,
            ),
            content: Text(
              'Rate and shift saved successfully.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: selectedTextColor,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: Text(
                  'OK',
                  style: AppTextStyles.buttonSmall.copyWith(
                    color: selectedTextColor,
                  ),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Unable to save rate and shift');
    }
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
  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);

  TimeOfDay finishTime = const TimeOfDay(hour: 18, minute: 0);

  final TextEditingController breakController = TextEditingController(
    text: '0',
  );

  final TextEditingController unpaidBreakController = TextEditingController(
    text: '0',
  );

  // Monday to Friday selected by default.
  final Set<int> selectedDays = {0, 1, 2, 3, 4};

  void dispose() {
    breakController.dispose();
    unpaidBreakController.dispose();
  }
}
