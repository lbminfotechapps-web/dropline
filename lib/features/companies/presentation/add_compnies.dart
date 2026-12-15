import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'dart:async';
import 'dart:convert';

import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import '../data/datasource/contractor_types.dart';
import 'share_invitation.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'bloc/sub_company_bloc.dart';
import 'bloc/sub_company_event.dart';
import 'bloc/sub_company_state.dart';

class AddCompaniesPage extends StatefulWidget {
  const AddCompaniesPage({
    super.key,
    required this.projectId,
    required this.companyId,
    this.projectMobile = '',
    this.projectName = '',
    this.companyName = '',
  });

  final String projectId;
  final String companyId;
  final String projectMobile;
  final String projectName;
  final String companyName;
  @override
  State<AddCompaniesPage> createState() => _AddCompaniesPageState();
}

class _AddCompaniesPageState extends State<AddCompaniesPage> {
  Color get _background => context.backgroundColor(AppColors.background);
  Color get _surface => context.surfaceColor(AppColors.surface);
  Color get _field => context.surfaceColor(AppColors.inputBackground);
  Color get _border => context.borderColor(AppColors.border);
  Color get _muted => context.mutedColor(AppColors.textSecondary);
  Color get _text => context.foregroundColor(AppColors.textPrimary);
  Color get _accent => context.accentColor(AppColors.primary);
  Color get _onAccent => WhiteAppTheme.isEnabled(context)
      ? Theme.of(context).colorScheme.onPrimary
      : AppColors.primaryText;

  final _formKey = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _tradeName = TextEditingController();
  final _tradeFieldKey = GlobalKey<FormFieldState<Set<String>>>();
  late final SubCompanyBloc _submitBloc;
  late final SubCompanyBloc _companiesBloc;
  String? _companiesLoadError;
  StreamSubscription<SubCompanyState>? _submitSubscription;
  bool _saving = false;
  List<String> _contractTypes = [];
  bool _loadingTypes = true;
  String? _typeError;
  String? _contractType;
  String? _worksUnderId;
  Map<String, String> _contractors = {};
  bool _loadingContractors = false;
  bool _contractorsLoaded = false;
  bool _contractorsLoadFailed = false;
  bool get _otherTradeSelected => _selectedTradeIds.contains('0');
  bool get _missingProjectDetails =>
      widget.projectId.trim().isEmpty || widget.companyId.trim().isEmpty;
  bool get _usesContractors => _contractType == 'Sub Sub Contractor';
  bool get _needsWorksUnder =>
      _contractType == 'Sub Contractor' || _usesContractors;

  void _selectContractType(String? value) {
    if (value == _contractType) return;
    setState(() {
      _contractType = value;
      _worksUnderId = null;
    });
    if (_usesContractors && !_contractorsLoaded) _loadContractors();
  }

  Future<void> _saveCompany() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted) return;
      if (userId.isEmpty ||
          widget.projectId.isEmpty ||
          widget.companyId.isEmpty) {
        throw Exception(
          'Missing user or project details. Reopen this project from Me.',
        );
      }
      _submitBloc.add(
        SubmitSubCompanyEvent(
          loginUserId: userId,
          companyId: _needsWorksUnder ? _worksUnderId! : widget.companyId,
          projectId: widget.projectId,
          tradeId: _selectedTradeIds.join(','),
          subCompanyName: _company.text.trim(),
          contractType: _contractType!,
          otherTradeName: _otherTradeSelected ? _tradeName.text.trim() : '',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _onSubmitState(SubCompanyState state) {
    if (!mounted) return;
    if (state is SubCompanyError) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.message)));
    } else if (state is SubCompanySuccess) {
      final company = state.subCompany;
      Navigator.of(context).pushReplacement<String, String>(
        MaterialPageRoute<String>(
          builder: (_) => ShareInvitationPage(
            subCompany: company,
            companyName: company.subCompanyName,
            projectName: company.projectName,
            ownerCompanyName: company.companyName,
            companyId: company.subCompanyNo,
            trade: company.tradeName,
          ),
        ),
      );
    }
  }

  Set<String> _selectedTradeIds = {};
  Map<String, String> _trades = {};
  bool _loadingTrades = true;
  String? _tradeError;

  @override
  void initState() {
    super.initState();
    _submitBloc = sl<SubCompanyBloc>();
    _companiesBloc = sl<SubCompanyBloc>();
    _loadCompanies();
    _submitSubscription = _submitBloc.stream.listen(_onSubmitState);
    if (_missingProjectDetails) {
      _loadingTypes = false;
    } else {
      _loadContractTypes();
    }
    _loadTrades();
  }

  Future<void> _loadCompanies() async {
    setState(() => _companiesLoadError = null);
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted) return;
      if (userId.trim().isEmpty) throw Exception('Missing user details');
      _companiesBloc.add(GetCompanyEvent(loginUserId: userId));
    } catch (_) {
      if (mounted)
        setState(() => _companiesLoadError = 'Could not load companies.');
    }
  }

  Future<void> _loadTrades() async {
    setState(() {
      _loadingTrades = true;
      _tradeError = null;
    });
    try {
      final response = await DioClient().client.post(ApiClient.get_trade);
      final dynamic data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (data is! Map) {
        throw const FormatException('Invalid trades response');
      }
      if (data['status'] != true) {
        throw Exception(data['message']?.toString() ?? 'Failed to load trades');
      }
      final dynamic result = data['result'];
      if (result is! List) {
        throw const FormatException('Invalid trades list');
      }
      final trades = <String, String>{};
      for (final item in result) {
        if (item is! Map) {
          throw const FormatException('Invalid trade entry');
        }
        final id = item['fld_trade_id']?.toString() ?? '';
        final name = item['fld_trade_name']?.toString() ?? '';
        final normalized = name.trim().toLowerCase();
        if (id.isNotEmpty &&
            id != '0' &&
            name.isNotEmpty &&
            normalized != 'other' &&
            normalized != 'others' &&
            normalized != 'other trade') {
          trades[id] = name;
        }
      }
      trades['0'] = 'Other';
      if (!mounted) return;
      setState(() {
        _trades = trades;
        _selectedTradeIds = _selectedTradeIds.intersection(trades.keys.toSet());
        _loadingTrades = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingTrades = false;
        _tradeError = 'Unable to load trades. Please retry.';
      });
    }
  }

  Future<void> _loadContractTypes() async {
    setState(() {
      _loadingTypes = true;
      _typeError = null;
    });
    try {
      final login = await sl<SecureStorage>().readLoginResponse();
      if (!mounted) return;
      final user = login?.result.firstOrNull;
      if (user == null || user.userId.trim().isEmpty) {
        throw StateError('Missing login details. Sign in again');
      }
      final types = await loadContractorTypes(
        dio: DioClient().client,
        userId: user.userId,
        loginMobile: user.mobileNo,
        projectMobile: widget.projectMobile,
        projectId: widget.projectId,
        companyId: widget.companyId,
      );
      if (!mounted) return;
      setState(() {
        _contractTypes = types;
        _loadingTypes = false;
        if (types.isEmpty) _typeError = 'No contractor types available';
      });
    } catch (error) {
      if (!mounted) return;
      if (kDebugMode) {
        debugPrint('get_contractors_type failed: $error');
      }
      setState(() {
        _loadingTypes = false;
        _typeError = switch (error) {
          StateError() => error.message,
          FormatException() => 'Invalid contractor type response',
          DioException() when error.response != null =>
            'Contractor type request failed (HTTP ${error.response?.statusCode})',
          DioException() => 'Could not reach the contractor type service',
          _ => 'Could not load contractor types',
        };
      });
    }
  }

  Future<void> _loadContractors() async {
    final contractorType = _contractType;
    if (_loadingContractors || contractorType == null || !_usesContractors) {
      return;
    }
    setState(() {
      _loadingContractors = true;
      _contractorsLoadFailed = false;
    });
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted) return;
      if (userId.trim().isEmpty) throw Exception('Missing user details');
      final params = <String, String>{
        'login_user_id': userId,
        'project_id': widget.projectId,
        'type': contractorType,
        'company_id': widget.companyId,
      };
      debugPrint('GET CONTRACTORS POST PARAMETERS: $params');

      final response = await DioClient().client.post(
        ApiClient.getContractors,
        data: FormData.fromMap(params),
      );
      final dynamic data = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (data is! Map || data['status'] != true || data['result'] is! List) {
        throw const FormatException('Invalid contractors response');
      }
      final contractors = <String, String>{};
      for (final item in data['result'] as List) {
        if (item is! Map) {
          throw const FormatException('Invalid contractor entry');
        }
        final id = item['fld_sub_company_id']?.toString().trim() ?? '';
        final name = item['fld_sub_company_name']?.toString().trim() ?? '';
        if (id.isNotEmpty && name.isNotEmpty) contractors[id] = name;
      }
      if (!mounted) return;
      setState(() {
        _contractors = contractors;
        _contractorsLoaded = true;
        _loadingContractors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingContractors = false;
        _contractorsLoadFailed = true;
      });
    }
  }

  @override
  void dispose() {
    _submitSubscription?.cancel();
    _submitBloc.close();
    _companiesBloc.close();
    _company.dispose();
    _tradeName.dispose();
    super.dispose();
  }

  Future<void> _selectTrades() async {
    FocusScope.of(context).unfocus();
    final selectedIds = {..._selectedTradeIds};
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Select trades',
              style: TextStyle(color: Colors.white),
            ),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final trade in _trades.entries)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        checkColor: Colors.white,
                        activeColor: Colors.blue.shade800,
                        side: const BorderSide(color: Colors.white54),
                        title: Text(
                          trade.value,
                          style: const TextStyle(color: Colors.white),
                        ),
                        value: selectedIds.contains(trade.key),
                        onChanged: (checked) => setDialogState(() {
                          if (checked == true) {
                            selectedIds.add(trade.key);
                          } else {
                            selectedIds.remove(trade.key);
                          }
                        }),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => Navigator.of(dialogContext).pop(selectedIds),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => _selectedTradeIds = selected);
    _tradeFieldKey.currentState?.didChange(selected);
  }

  String? _validateTrades() {
    if (_selectedTradeIds.isEmpty) return 'Select at least one trade';
    return null;
  }

  InputDecoration _decoration({String? hint, bool readOnly = false}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: _border),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: _muted),
      filled: true,
      fillColor: readOnly ? _field : _surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: _accent)),
    );
  }

  Widget _fieldLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final inputStyle = TextStyle(fontSize: 13, color: _text);
    final showTrades = _company.text.trim().isNotEmpty;
    final showContract =
        showTrades &&
        _selectedTradeIds.isNotEmpty &&
        (!_otherTradeSelected || _tradeName.text.trim().isNotEmpty);
    final busy = _loadingTrades || _saving;
    final canAddTrade = !busy && _tradeError == null;
    final canSelectTrade = canAddTrade && _trades.isNotEmpty;

    return Scaffold(
      backgroundColor: _background,
      appBar: CustomAppBar(
        title: 'Add company',
        subtitle: widget.projectName,
        backgroundColor: _background,
      ),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: _text),
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            _fieldLabel('Company name'),
                            TextFormField(
                              controller: _company,
                              autofocus: true,
                              onChanged: (_) => setState(() {}),
                              onFieldSubmitted: (_) {
                                if (_company.text.trim().isNotEmpty &&
                                    canSelectTrade) {
                                  _selectTrades();
                                }
                              },
                              readOnly: _saving,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              style: inputStyle,
                              cursorColor: _accent,
                              decoration: _decoration(
                                hint: 'e.g. Spark Electrical',
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Enter a company name'
                                  : null,
                            ),
                            if (showTrades) ...[
                              const SizedBox(height: 14),
                              _fieldLabel('Trades'),
                              FormField<Set<String>>(
                                key: _tradeFieldKey,
                                validator: (_) => _validateTrades(),
                                builder: (field) => OutlinedButton(
                                  onPressed: canSelectTrade
                                      ? _selectTrades
                                      : null,
                                  style: OutlinedButton.styleFrom(
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.zero,
                                    side: BorderSide.none,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                  ),
                                  child: InputDecorator(
                                    decoration: _decoration().copyWith(
                                      fillColor: AppColors.surface,
                                      errorText: field.errorText,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _loadingTrades
                                                ? 'Loading trades…'
                                                : _selectedTradeIds.isEmpty
                                                ? 'Select Trades'
                                                : _selectedTradeIds
                                                      .map((id) => _trades[id]!)
                                                      .join(', '),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_drop_down,
                                          color: Colors.white54,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (_tradeError != null)
                                TextButton(
                                  onPressed: _loadTrades,
                                  child: Text(_tradeError!),
                                )
                              else if (!_loadingTrades && _trades.isEmpty)
                                const Text(
                                  'No trades available',
                                  style: TextStyle(fontSize: 11),
                                ),
                              if (_otherTradeSelected) ...[
                                const SizedBox(height: 12),
                                _fieldLabel('Another trade'),
                                TextFormField(
                                  controller: _tradeName,
                                  onChanged: (_) => setState(() {}),
                                  enabled: !_saving,
                                  style: inputStyle,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: _decoration(
                                    hint: 'Enter trade name',
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Enter a trade name'
                                      : null,
                                ),
                              ],
                            ],
                            if (showContract) ...[
                              const SizedBox(height: 14),
                              _fieldLabel('Contractor type'),
                              DropdownButtonFormField<String>(
                                initialValue: _contractType,
                                decoration: _decoration().copyWith(
                                  fillColor: AppColors.surface,
                                ),
                                hint: Text(
                                  _loadingTypes
                                      ? 'Loading contractor types…'
                                      : 'Select contractor type',
                                  style: inputStyle.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                dropdownColor: AppColors.surface,
                                iconEnabledColor: Colors.white,
                                style: inputStyle.copyWith(color: Colors.white),
                                items: [
                                  for (final type in _contractTypes)
                                    DropdownMenuItem(
                                      value: type,
                                      child: Text(type),
                                    ),
                                ],
                                onChanged: _saving || _contractTypes.isEmpty
                                    ? null
                                    : _selectContractType,
                                validator: (value) => value == null
                                    ? 'Select a contractor type'
                                    : null,
                              ),
                              if (_missingProjectDetails)
                                Text(
                                  widget.projectId.trim().isEmpty
                                      ? 'Missing project ID. Reopen My workspace.'
                                      : 'The selected project has no company ID.',
                                )
                              else if (_typeError != null)
                                TextButton(
                                  onPressed: _loadContractTypes,
                                  child: Text('$_typeError. Retry'),
                                ),
                              if (_needsWorksUnder) ...[
                                const SizedBox(height: 14),
                                _fieldLabel('Works under'),
                                BlocBuilder<SubCompanyBloc, SubCompanyState>(
                                  bloc: _companiesBloc,
                                  builder: (context, state) {
                                    final companies = _usesContractors
                                        ? _contractors
                                        : <String, String>{
                                            if (state is GetCompanySuccess)
                                              for (final company
                                                  in state.companies)
                                                if (company.companyId
                                                        .trim()
                                                        .isNotEmpty &&
                                                    company.companyName
                                                        .trim()
                                                        .isNotEmpty)
                                                  company.companyId:
                                                      company.companyName,
                                          };
                                    final loading = _usesContractors
                                        ? _loadingContractors
                                        : state is SubCompanyLoading ||
                                              (state is SubCompanyInitial &&
                                                  _companiesLoadError == null);
                                    final error = _usesContractors
                                        ? _contractorsLoadFailed
                                        : state is SubCompanyError ||
                                              _companiesLoadError != null;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        DropdownButtonFormField<String>(
                                          key: ValueKey(_contractType),
                                          initialValue:
                                              companies.containsKey(
                                                _worksUnderId,
                                              )
                                              ? _worksUnderId
                                              : null,
                                          isExpanded: true,
                                          decoration: _decoration(
                                            hint: loading
                                                ? 'Loading companies...'
                                                : companies.isEmpty
                                                ? 'No companies found'
                                                : 'Select company',
                                          ),
                                          dropdownColor: _surface,
                                          style: inputStyle,
                                          items: [
                                            for (final company
                                                in companies.entries)
                                              DropdownMenuItem(
                                                value: company.key,
                                                child: Text(
                                                  company.value,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                          ],
                                          onChanged:
                                              _saving ||
                                                  loading ||
                                                  error ||
                                                  companies.isEmpty
                                              ? null
                                              : (value) => setState(
                                                  () => _worksUnderId = value,
                                                ),
                                          validator: (value) =>
                                              value == null || value.isEmpty
                                              ? 'Select a company'
                                              : null,
                                        ),
                                        if (error)
                                          TextButton(
                                            onPressed: _loadingTrades || _saving
                                                ? null
                                                : _usesContractors
                                                ? _loadContractors
                                                : _loadCompanies,
                                            child: const Text(
                                              'Could not load companies. Retry',
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  5,
                                  14,
                                  5,
                                  12,
                                ),
                                child: Text(
                                  'Invite the company admin next.',
                                  style: TextStyle(fontSize: 10, color: _muted),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _onAccent,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed:
                      canSelectTrade && showContract && _contractType != null
                      ? _saveCompany
                      : null,
                  child: Text(_saving ? 'Saving…' : 'Add company'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
