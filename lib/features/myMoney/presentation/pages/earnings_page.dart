import 'package:dropline/features/myMoney/data/model/earning_model.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/app_text_styles.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'rate_shift_storage.dart';

class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  Color get primaryColor => context.accentColor(AppColors.primary);
  Color get textColor => context.foregroundColor(AppColors.textPrimary);
  Color get borderColor => context.borderColor(AppColors.border);
  Color get lightGreen => context.selectedColor(AppColors.surface);
  Color get secondaryText => context.mutedColor(AppColors.textSecondary);
  Color get inputColor => context.surfaceColor(AppColors.inputBackground);
  Color get cardColor => context.surfaceColor(AppColors.cardBackground);
  Color get selectedTextColor =>
      WhiteAppTheme.isEnabled(context) ? Colors.white : AppColors.primaryText;

  bool _isLoading = true;
  bool _loadFailed = false;

  List<Map<String, dynamic>> _savedProjects = [];

  String? _selectedProject;
  String _selectedFilter = 'All dates';

  DateTime _fromDate = DateUtils.dateOnly(DateTime.now());
  DateTime _toDate = DateUtils.dateOnly(DateTime.now());

  List<EarningModel> _earnings = [];

  final List<String> _weekDays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  @override
  void initState() {
    super.initState();
    _loadSavedProjects();
  }

  // ==========================================
  // LOAD SAVED RATE AND SHIFT
  // ==========================================

  Future<void> _loadSavedProjects() async {
    try {
      final projects = await RateShiftStorage.getAllRateShifts();

      if (!mounted) return;

      setState(() {
        _savedProjects = projects;

        if (projects.isNotEmpty) {
          _selectedProject = projects.first['project'].toString();
        }

        _isLoading = false;
        _loadFailed = false;
      });

      _applyFilter('All dates');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Map<String, dynamic>? get _currentProject {
    for (final project in _savedProjects) {
      if (project['project'] == _selectedProject) {
        return project;
      }
    }

    return null;
  }

  DateTime get _effectiveDate {
    final date = DateTime.tryParse(
      _currentProject?['effectiveFrom']?.toString() ?? '',
    );

    return DateUtils.dateOnly(date ?? DateTime.now());
  }

  // ==========================================
  // TOTAL EARNINGS
  // ==========================================

  double get _totalAmount {
    return _earnings.fold<double>(0, (total, item) => total + item.amount);
  }

  double get _totalHours {
    return _earnings.fold<double>(
      0,
      (total, item) => total + item.workingHours,
    );
  }

  int get _totalDays {
    return _earnings
        .map((item) => DateFormat('yyyy-MM-dd').format(item.date))
        .toSet()
        .length;
  }

  // ==========================================
  // DATE FILTER
  // ==========================================

  void _applyFilter(String filter) {
    final today = DateUtils.dateOnly(DateTime.now());

    setState(() {
      _selectedFilter = filter;
      _toDate = today;

      switch (filter) {
        case 'This week':
          _fromDate = DateTime(
            today.year,
            today.month,
            today.day - (today.weekday - 1),
          );
          break;

        case 'This month':
          _fromDate = DateTime(today.year, today.month, 1);
          break;

        case 'All dates':
          _fromDate = _effectiveDate;
          break;
      }
    });

    _calculateEarnings();
  }

  // ==========================================
  // CALCULATE EARNINGS
  // ==========================================

  void _calculateEarnings() {
    final List<EarningModel> result = [];

    final project = _currentProject;

    if (project == null) {
      setState(() {
        _earnings = [];
      });
      return;
    }

    final double rate = double.tryParse(project['rate'].toString()) ?? 0;

    final String rateType = project['rateType'].toString();

    final List<dynamic> shifts = project['shifts'] as List? ?? [];

    DateTime currentDate = _fromDate.isBefore(_effectiveDate)
        ? _effectiveDate
        : _fromDate;

    while (!currentDate.isAfter(_toDate)) {
      final String dayName = _weekDays[currentDate.weekday - 1];

      bool dayRateApplied = false;

      for (final rawShift in shifts) {
        final shift = Map<String, dynamic>.from(rawShift);

        final List<String> selectedDays = List<String>.from(
          shift['days'] ?? [],
        );

        if (!selectedDays.contains(dayName)) {
          continue;
        }

        final String startTime = shift['startTime'].toString();

        final String finishTime = shift['finishTime'].toString();

        final int startMinutes = _timeToMinutes(startTime);

        final int finishMinutes = _timeToMinutes(finishTime);

        int totalMinutes = finishMinutes - startMinutes;

        // Overnight shift support.
        if (totalMinutes < 0) {
          totalMinutes += 1440;
        }

        final int breakMinutes =
            int.tryParse(shift['breakTime'].toString()) ?? 0;

        final int unpaidBreakMinutes =
            int.tryParse(shift['unpaidBreak'].toString()) ?? 0;

        final double workingHours =
            (totalMinutes - breakMinutes).clamp(0, 1440) / 60.0;

        final double payableHours =
            (totalMinutes - unpaidBreakMinutes).clamp(0, 1440) / 60.0;

        double amount = 0;

        if (rateType == 'Hour') {
          amount = payableHours * rate;
        } else {
          // Apply daily rate once per date,
          // even when multiple shifts exist.
          if (!dayRateApplied) {
            amount = rate;
            dayRateApplied = true;
          }
        }

        result.add(
          EarningModel(
            date: currentDate,
            project: _selectedProject!,
            startTime: startTime,
            finishTime: finishTime,
            workingHours: workingHours,
            payableHours: payableHours,
            rate: rate,
            amount: amount,
            breakMinutes: breakMinutes,
            unpaidBreakMinutes: unpaidBreakMinutes,
            rateType: rateType,
          ),
        );
      }

      currentDate = DateTime(
        currentDate.year,
        currentDate.month,
        currentDate.day + 1,
      );
    }

    result.sort((a, b) => b.date.compareTo(a.date));

    setState(() {
      _earnings = result;
    });
  }

  int _timeToMinutes(String time) {
    final parts = time.split(':');

    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  String _formatTime(String time) {
    final parts = time.split(':');

    final date = DateTime(2026, 1, 1, int.parse(parts[0]), int.parse(parts[1]));

    return DateFormat('h:mm a').format(date);
  }

  String _formatHours(double hours) {
    if (hours == hours.roundToDouble()) {
      return hours.toInt().toString();
    }

    return hours.toStringAsFixed(2);
  }

  String _currency(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  // ==========================================
  // DATE PICKER
  // ==========================================

  Future<void> _selectDate({required bool isFromDate}) async {
    final today = DateUtils.dateOnly(DateTime.now());

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _fromDate : _toDate,
      firstDate: DateTime(2000),
      lastDate: today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: primaryColor,
              onPrimary: selectedTextColor,
              surface: cardColor,
              onSurface: textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      _selectedFilter = 'Custom';

      if (isFromDate) {
        _fromDate = pickedDate;

        if (_fromDate.isAfter(_toDate)) {
          _toDate = _fromDate;
        }
      } else {
        _toDate = pickedDate;

        if (_toDate.isBefore(_fromDate)) {
          _fromDate = _toDate;
        }
      }
    });

    _calculateEarnings();
  }

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(AppColors.background),
      appBar: const CustomAppBar(title: 'Earnings'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    )
                  : _loadFailed
                  ? Center(
                      child: TextButton(
                        onPressed: _loadSavedProjects,
                        child: Text('Unable to load data. Retry'),
                      ),
                    )
                  : _savedProjects.isEmpty
                  ? _buildEmptyProjects()
                  : _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Project'),

          const SizedBox(height: 10),

          _buildProjectDropdown(),

          const SizedBox(height: 22),

          _buildFilterButtons(),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildDateField(
                  title: 'From',
                  date: _fromDate,
                  onTap: () {
                    _selectDate(isFromDate: true);
                  },
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _buildDateField(
                  title: 'To',
                  date: _toDate,
                  onTap: () {
                    _selectDate(isFromDate: false);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _buildTotalEarningsCard(),

          const SizedBox(height: 20),

          _buildDayByDayHeader(),

          const SizedBox(height: 12),

          if (_earnings.isEmpty)
            _buildEmptyEarnings()
          else
            ..._earnings.map(
              (earning) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildEarningCard(earning),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // COMMON LABEL
  // ==========================================

  Widget _buildLabel(String title) {
    return Text(
      title,
      style: AppTextStyles.custom(
        color: textColor,
        fontSize: 14,
        fontWeight: FontWeight.w700,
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
          isExpanded: true,
          value: _selectedProject,
          dropdownColor: inputColor,
          borderRadius: BorderRadius.circular(12),
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: secondaryText),
          style: AppTextStyles.custom(
            color: textColor,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          items: _savedProjects.map((project) {
            final name = project['project'].toString();

            return DropdownMenuItem<String>(value: name, child: Text(name));
          }).toList(),
          onChanged: (value) {
            if (value == null) return;

            setState(() {
              _selectedProject = value;
            });

            _applyFilter('All dates');
          },
        ),
      ),
    );
  }

  // ==========================================
  // DATE FILTER BUTTONS
  // ==========================================

  Widget _buildFilterButtons() {
    final filters = ['This week', 'This month', 'All dates'];

    return Row(
      children: List.generate(filters.length, (index) {
        final filter = filters[index];

        final bool selected = filter == _selectedFilter;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 2 ? 0 : 7),
            child: GestureDetector(
              onTap: () {
                _applyFilter(filter);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 43,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? lightGreen : inputColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? primaryColor : borderColor,
                  ),
                ),
                child: Text(
                  filter,
                  style: AppTextStyles.custom(
                    fontSize: 13,
                    color: selected ? primaryColor : secondaryText,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
  // DATE FIELD
  // ==========================================

  Widget _buildDateField({
    required String title,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(title),

        const SizedBox(height: 8),

        Material(
          color: inputColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('dd-MM-yyyy').format(date),
                      style: AppTextStyles.custom(
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                  ),

                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: textColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // TOTAL EARNINGS CARD
  // ==========================================

  Widget _buildTotalEarningsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 23),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total estimated earnings',
            style: AppTextStyles.custom(
              fontSize: 14,
              color: secondaryText,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            _currency(_totalAmount),
            style: AppTextStyles.custom(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            '${_formatHours(_totalHours)} hours'
            ' · $_totalDays ${_totalDays == 1 ? 'day' : 'days'}',
            style: AppTextStyles.custom(fontSize: 14, color: secondaryText),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DAY BY DAY HEADER
  // ==========================================

  Widget _buildDayByDayHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Day by day',
          style: AppTextStyles.custom(
            color: textColor,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),

        Text(
          'Scheduled shifts',
          style: AppTextStyles.custom(color: secondaryText, fontSize: 12),
        ),
      ],
    );
  }

  // ==========================================
  // DAILY EARNING CARD
  // ==========================================

  Widget _buildEarningCard(EarningModel earning) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: inputColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('EEE, d MMM').format(earning.date),
                style: AppTextStyles.custom(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),

              Text(
                _currency(earning.amount),
                style: AppTextStyles.custom(
                  color: primaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTimeText('In ', _formatTime(earning.startTime)),

              _buildTimeText('Out ', _formatTime(earning.finishTime)),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            '${_formatHours(earning.workingHours)} hours'
            '${earning.rateType == 'Day' && earning.amount > 0 ? ' · 1 day' : ''}',
            style: AppTextStyles.custom(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: Text(
                  earning.rateType == 'Hour'
                      ? '${_formatHours(earning.payableHours)} hrs'
                            ' × ${_currency(earning.rate)}/hr'
                      : earning.amount > 0
                      ? '1 day × ${_currency(earning.rate)}/day'
                      : 'Included in daily rate',
                  style: AppTextStyles.custom(
                    color: secondaryText,
                    fontSize: 13,
                  ),
                ),
              ),

              Text(
                '${earning.breakMinutes}m break',
                style: AppTextStyles.custom(color: secondaryText, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeText(String label, String value) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: label,
            style: AppTextStyles.custom(color: secondaryText, fontSize: 13),
          ),

          TextSpan(
            text: value,
            style: AppTextStyles.custom(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // EMPTY STATES
  // ==========================================

  Widget _buildEmptyProjects() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 75,
              width: 75,
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                color: primaryColor,
                size: 36,
              ),
            ),

            const SizedBox(height: 18),

            Text(
              'No earnings available',
              style: AppTextStyles.custom(
                fontSize: 18,
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Please add a project rate and shift '
              'to calculate your earnings.',
              textAlign: TextAlign.center,
              style: AppTextStyles.custom(fontSize: 14, color: secondaryText),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: inputColor,
                elevation: 0,
              ),
              child: Text('Go to My money'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyEarnings() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_today_outlined, color: secondaryText, size: 35),

          SizedBox(height: 12),

          Text(
            'No earnings for selected dates',
            textAlign: TextAlign.center,
            style: AppTextStyles.custom(fontSize: 14, color: secondaryText),
          ),
        ],
      ),
    );
  }
}
