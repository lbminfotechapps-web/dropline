import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/features/event/presentation/pages/add_event.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/features/companies/domain/usecase/submit_sub_company_usecase.dart';
import 'package:dropline/features/companies/presentation/trade_selector.dart';

import '../../domain/entity/project_submission.dart';
import '../../domain/usecase/submit_project_usecase.dart';

void openCreatedProjectSetup(
  NavigatorState navigator,
  SubmittedProject project,
) {
  navigator.push<void>(
    MaterialPageRoute<void>(
      builder: (_) => project.projectType.trim().toLowerCase() == 'personal'
          ? AddEventPage(
              projectId: project.projectId,
              projectName: project.projectName,
              isPersonal: true,
              hideAddEvent: true,
            )
          : ProjectSetupPage(
        projectId: project.projectId,
        projectMobile: project.projectMobile,
        projectName: project.projectName,
        companyId: project.companyId,
        companyName: project.companyName,
        createdById: project.createdById,
        createdByName: project.createdByName,
        showCompanyInSubtitle: false,
        onBackToProject: () => navigator.pop(),
      ),
    ),
  );
}

class NewProjectPage extends StatefulWidget {
  const NewProjectPage({super.key, this.showProjectTypeSelector = true});

  final bool showProjectTypeSelector;

  @override
  State<NewProjectPage> createState() => _NewProjectPageState();
}

class _NewProjectPageState extends State<NewProjectPage> {
  static const _background = Color(0xFF092A3B);
  static const _surface = Color(0xFF0D3042);
  static const _border = Color(0xFF31576B);
  static const _muted = Color(0xFF8EB5C9);
  static const _primaryAccent = AppColors.primary;
  final _formKey = GlobalKey<FormState>();
  final _project = TextEditingController();
  final _company = TextEditingController();
  final _otherTrade = TextEditingController();
  Map<String, String> _trades = {};
  Set<String> _selectedTrades = {};
  bool _loadingTrades = true;
  String? _tradeError;
  bool _business = true;
  bool _showNewCompany = false;
  bool _isSubmitting = false;
  final _companyFocus = FocusNode();
  Map<String, String> _companies = {};
  String? _selectedCompanyId;
  bool _loadingCompanies = true;

  @override
  void initState() {
    super.initState();
    _project.addListener(_refreshForm);
    _company.addListener(_refreshForm);
    _otherTrade.addListener(_refreshForm);
    _loadCompanies();
    _loadTrades();
  }

  Future<void> _loadTrades() async {
    setState(() {
      _loadingTrades = true;
      _tradeError = null;
    });
    try {
      final trades = await loadTrades();
      if (mounted)
        setState(() {
          _trades = trades;
          _loadingTrades = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _loadingTrades = false;
          _tradeError = 'Unable to load trades. Please retry.';
        });
    }
  }

  Future<void> _selectTrades() async {
    final selected = await showTradeSelection(
      context,
      _trades,
      _selectedTrades,
    );
    if (mounted && selected != null) setState(() => _selectedTrades = selected);
  }

  void _refreshForm() {
    if (mounted) setState(() {});
  }

  Future<void> _loadCompanies() async {
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      if (userId.isEmpty) {
        setState(() {
          _loadingCompanies = false;
          _showNewCompany = true;
        });
        return;
      }
      final companies = await sl<SubmitSubCompanyUsecase>().getMainCompany(
        loginUserId: userId,
      );
      if (!mounted) return;
      setState(() {
        _companies = {
          for (final company in companies)
            if (company.companyId.trim().isNotEmpty &&
                company.companyName.trim().isNotEmpty)
              company.companyId.trim(): company.companyName.trim(),
        };
        _loadingCompanies = false;
        _showNewCompany = _companies.isEmpty;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingCompanies = false;
        _showNewCompany = true;
      });
    }
  }

  @override
  void dispose() {
    _project.dispose();
    _company.dispose();
    _otherTrade.dispose();
    _companyFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    if (_business && !_showNewCompany && _selectedCompanyId == null) {
      _showError('Select a company or tap + New.');
      return;
    }

    final projectName = _project.text.trim();
    final projectType = _business ? 'Business' : 'Personal';
    final companyName = _business && _showNewCompany
        ? _company.text.trim()
        : '';
    final companyId = _business && !_showNewCompany
        ? _selectedCompanyId ?? ''
        : '';
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (userId.trim().isEmpty) {
        _showError('Sign in to create a project.');
        return;
      }

      final response = await sl<SubmitProjectUsecase>()(
        ProjectSubmission(
          userId: userId,
          projectType: projectType,
          projectName: projectName,
          companyId: companyId,
          newCompanyName: companyName,
          tradeId: _business ? _selectedTrades.join(',') : '',
          otherTradeName: _business && _selectedTrades.contains('0')
              ? _otherTrade.text.trim()
              : '',
        ),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

      if (!response.status) {
        _showError(
          response.message.isEmpty
              ? 'Could not create project.'
              : response.message,
        );
        return;
      }
      if (response.result.isEmpty ||
          response.result.first.projectId.trim().isEmpty) {
        _showError('The server did not return the new project ID.');
        return;
      }

      final created = response.result.first;
      var projectMobile = '';
      var createdByName = '';
      try {
        final login = await sl<SecureStorage>().readLoginResponse();
        final user = login?.result.firstOrNull;
        if (user?.userId.trim() == userId.trim()) {
          projectMobile = user?.mobileNo.trim() ?? '';
          createdByName = user?.name.trim() ?? '';
        }
      } catch (_) {
        // The contractor type service remains available if login details cannot be read.
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.of(context).pop(
        SubmittedProject(
          projectId: created.projectId,
          projectName: created.projectName,
          projectType: projectType,
          companyId: created.companyId.trim().isNotEmpty ? created.companyId : companyId,
          companyName: created.companyName.trim().isNotEmpty
              ? created.companyName
              : (_showNewCompany ? companyName : (_companies[companyId] ?? '')),
          projectMobile: projectMobile,
          createdById: userId,
          createdByName: createdByName,
        ),
      );
    } catch (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _showError('Could not create project. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(_background),
      appBar: const CustomAppBar(title: 'New project'),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final s = constraints.maxWidth / 210;
            Text label(
              String value, {
              double size = 6.5,
              Color? color,
              bool bold = false,
            }) => Text(
              value,
              style: TextStyle(
                fontSize: size * s,
                color: color ?? context.mutedColor(_muted),
                fontWeight: bold ? FontWeight.w500 : FontWeight.w500,
                letterSpacing: .15 * s,
              ),
            );
            OutlineInputBorder border(Color color) => OutlineInputBorder(
              borderRadius: BorderRadius.circular(5 * s),
              borderSide: BorderSide(color: color),
            );
            Widget field(
              TextEditingController controller, {
              required String hint,
              FocusNode? focus,
              bool autofocus = false,
            }) => TextFormField(
              controller: controller,
              readOnly: _isSubmitting,
              focusNode: focus,
              autofocus: autofocus,
              style: TextStyle(
                color: context.foregroundColor(const Color(0xFFE4EFF5)),
                fontSize: 7 * s,
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: context.mutedColor(_muted)),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 6 * s,
                  vertical: 8 * s,
                ),
                filled: true,
                fillColor: context.surfaceColor(_surface),
                enabledBorder: border(context.borderColor(_border)),
                focusedBorder: border(context.mutedColor(_muted)),
                errorBorder: border(Colors.redAccent),
                focusedErrorBorder: border(Colors.redAccent),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10 * s, 6 * s, 10 * s, 10 * s),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 16 * s).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.showProjectTypeSelector) ...[
                          label('Business or personal'),
                          SizedBox(height: 4 * s),
                          Row(
                            children: [true, false]
                                .map(
                                  (business) => Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: business ? 4 * s : 0,
                                      ),
                                      child: SizedBox(
                                        height: 20 * s,
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            backgroundColor:
                                                _business == business
                                                ? _primaryAccent
                                                : context.surfaceColor(
                                                    _surface,
                                                  ),
                                            side: BorderSide(
                                              color: _business == business
                                                  ? context.accentColor(
                                                      _primaryAccent,
                                                    )
                                                  : context.borderColor(
                                                      _border,
                                                    ),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(6 * s),
                                            ),
                                          ),
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => setState(
                                                  () => _business = business,
                                                ),
                                          child: label(
                                            business ? 'Business' : 'Personal',
                                            color: _business == business
                                                ? context.backgroundColor(
                                                    _background,
                                                  )
                                                : context.mutedColor(_muted),
                                            bold: true,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          SizedBox(height: 6 * s),
                        ],
                        label('Project name', bold: true),
                        SizedBox(height: 3 * s),
                        field(
                          _project,
                          hint: 'Enter project name',
                          autofocus: true,
                        ),
                        if (_business && _project.text.trim().isNotEmpty) ...[
                          SizedBox(height: 6 * s),
                          if (_loadingCompanies) label('Loading companies…'),
                          if (_companies.isNotEmpty && !_showNewCompany) ...[
                            label('Your company', bold: true),
                            SizedBox(height: 3 * s),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 24 * s,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6 * s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.surfaceColor(_surface),
                                      border: Border.all(
                                        color: context.borderColor(_border),
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        5 * s,
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isExpanded: true,
                                        value: _selectedCompanyId,
                                        dropdownColor: context.surfaceColor(
                                          _surface,
                                        ),
                                        hint: label(
                                          'Select a company',
                                          size: 7,
                                        ),
                                        items: [
                                          for (final company
                                              in _companies.entries)
                                            DropdownMenuItem(
                                              value: company.key,
                                              child: Text(
                                                company.value,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 7 * s,
                                                  color: context
                                                      .foregroundColor(
                                                        const Color(0xFFE4EFF5),
                                                      ),
                                                ),
                                              ),
                                            ),
                                        ],
                                        onChanged:
                                            _isSubmitting || _companies.isEmpty
                                            ? null
                                            : (companyId) => setState(() {
                                                _selectedCompanyId = companyId;
                                                _showNewCompany = false;
                                              }),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 6 * s),
                                SizedBox(
                                  width: 44 * s,
                                  height: 24 * s,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      side: BorderSide(
                                        color: context.accentColor(
                                          _primaryAccent,
                                        ),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          6 * s,
                                        ),
                                      ),
                                    ),
                                    onPressed: _isSubmitting
                                        ? null
                                        : () {
                                            setState(() {
                                              _showNewCompany = true;
                                              _selectedCompanyId = null;
                                            });
                                            WidgetsBinding.instance
                                                .addPostFrameCallback((_) {
                                                  if (mounted &&
                                                      _showNewCompany) {
                                                    _companyFocus
                                                        .requestFocus();
                                                  }
                                                });
                                          },
                                    child: label(
                                      '+ New',
                                      color: _primaryAccent,
                                      bold: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_showNewCompany) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                label('New company name', bold: true),
                                if (_companies.isNotEmpty)
                                  TextButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () {
                                            setState(
                                              () => _showNewCompany = false,
                                            );
                                            _companyFocus.unfocus();
                                          },
                                    child: const Text('Cancel'),
                                  ),
                              ],
                            ),
                            SizedBox(height: 3 * s),
                            field(
                              _company,
                              hint: 'Enter new company name',
                              focus: _companyFocus,
                            ),
                          ],
                          if (_selectedCompanyId != null ||
                              (_showNewCompany &&
                                  _company.text.trim().isNotEmpty)) ...[
                            SizedBox(height: 6 * s),
                            label('Trades', bold: true),
                            SizedBox(height: 3 * s),
                            OutlinedButton(
                              onPressed:
                                  _isSubmitting ||
                                      _loadingTrades ||
                                      _tradeError != null
                                  ? null
                                  : _selectTrades,
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                padding: EdgeInsets.zero,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: context.surfaceColor(
                                    AppColors.surface,
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(9),
                                    borderSide: BorderSide(
                                      color: context.borderColor(_border),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(9),
                                    borderSide: BorderSide(
                                      color: context.borderColor(_border),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _loadingTrades
                                            ? 'Loading trades…'
                                            : _selectedTrades.isEmpty
                                            ? 'Select Trades'
                                            : _selectedTrades
                                                  .map(
                                                    (id) => _trades[id] ?? id,
                                                  )
                                                  .join(', '),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: context.foregroundColor(
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      color: context.mutedColor(Colors.white54),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_tradeError != null)
                              TextButton(
                                onPressed: _loadTrades,
                                child: Text('$_tradeError Retry'),
                              ),
                            if (_selectedTrades.contains('0')) ...[
                              SizedBox(height: 8 * s),
                              label('Another trade', bold: true),
                              SizedBox(height: 3 * s),
                              field(_otherTrade, hint: 'Enter trade name'),
                            ],
                            SizedBox(height: 6 * s),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7 * s,
                                vertical: 6 * s,
                              ),
                              decoration: BoxDecoration(
                                color: context
                                    .surfaceColor(_surface)
                                    .withValues(alpha: .6),
                                borderRadius: BorderRadius.circular(5 * s),
                              ),
                              child: label(
                                'Your role on this project: Company owner',
                              ),
                            ),
                          ],
                          // SizedBox(height: 24 * s),
                          // if (_companies.isNotEmpty)
                          //   label('Select an existing company or tap + New.'),
                        ],

                        SizedBox(height: 10 * s),
                        if (_project.text.trim().isNotEmpty &&
                            (!_business ||
                                (_showNewCompany
                                        ? _company.text.trim().isNotEmpty
                                        : _selectedCompanyId != null) &&
                                    _selectedTrades.isNotEmpty &&
                                    (!_selectedTrades.contains('0') ||
                                        _otherTrade.text.trim().isNotEmpty)))
                          SizedBox(
                            height: 27 * s,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _primaryAccent,
                                foregroundColor: _background,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6 * s),
                                ),
                              ),
                              onPressed: _isSubmitting ? null : _submit,
                              child: label(
                                _isSubmitting
                                    ? 'Creating project…'
                                    : 'Create project',
                                size: 7,
                                color: _background,
                                bold: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
