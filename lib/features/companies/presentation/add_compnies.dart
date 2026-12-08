import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'dart:async';
import 'dart:convert';

import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'find_company.dart';
import 'share_invitation.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'bloc/sub_company_bloc.dart';
import 'bloc/sub_company_event.dart';
import 'bloc/sub_company_state.dart';

class AddCompaniesPage extends StatefulWidget {
  const AddCompaniesPage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectName = '',
    this.companyName = '',
  });

  final String projectId;
  final String companyId;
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
  String? _tradeNameError;
  final _tradeFieldKey = GlobalKey<FormFieldState<Set<String>>>();
  late final SubCompanyBloc _submitBloc;
  StreamSubscription<SubCompanyState>? _submitSubscription;
  bool _saving = false;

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
          companyId: widget.companyId,
          projectId: widget.projectId,
          tradeId: _selectedTradeIds.join(','),
          subCompanyName: _company.text.trim(),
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
  final _draftTradeIds = <String>{};
  int _nextDraftTradeId = 0;
  bool _loadingTrades = true;
  String? _tradeError;

  @override
  void initState() {
    super.initState();
    _submitBloc = sl<SubCompanyBloc>();
    _submitSubscription = _submitBloc.stream.listen(_onSubmitState);
    _loadTrades();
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
        if (id.isNotEmpty && name.isNotEmpty) {
          trades[id] = name;
        }
      }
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

  @override
  void dispose() {
    _submitSubscription?.cancel();
    _submitBloc.close();
    _company.dispose();
    _tradeName.dispose();
    super.dispose();
  }

  void _findCompany() {
    final navigator = Navigator.of(context);
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FindCompanyScreen(
          projectId: widget.projectId,
          companyId: widget.companyId,
          projectName: widget.projectName,
          onCreateCompany: () => navigator.pop(),
        ),
      ),
    );
  }

  Future<void> _selectTrades() async {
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

  void _addTradeByName() {
    final name = _tradeName.text.trim();
    if (name.isEmpty) {
      setState(() => _tradeNameError = 'Enter a trade name');
      return;
    }

    final normalizedName = name.toLowerCase();
    String? tradeId;
    for (final trade in _trades.entries) {
      if (trade.value.trim().toLowerCase() == normalizedName) {
        tradeId = trade.key;
        break;
      }
    }

    setState(() {
      if (tradeId == null) {
        String draftId;
        do {
          draftId = 'draft-trade-${_nextDraftTradeId++}';
        } while (_trades.containsKey(draftId));
        _trades[draftId] = name;
        _draftTradeIds.add(draftId);
        tradeId = draftId;
      }
      _selectedTradeIds = {..._selectedTradeIds, tradeId!};
      _tradeNameError = null;
    });
    _tradeName.clear();
    _tradeFieldKey.currentState?.didChange(_selectedTradeIds);
  }

  String? _validateTrades() {
    if (_selectedTradeIds.isEmpty) return 'Select at least one trade';
    if (_selectedTradeIds.any(_draftTradeIds.contains)) {
      return 'New trades must be registered before saving this company.';
    }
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
    final busy = _loadingTrades || _saving;
    final canAddTrade = !busy && _tradeError == null;
    final canSelectTrade = canAddTrade && _trades.isNotEmpty;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        toolbarHeight: 56,
        leadingWidth: 36,
        titleSpacing: 2,
        foregroundColor: _text,
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add company',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            if (widget.projectName.isNotEmpty)
              Text(
                widget.projectName,
                style: TextStyle(fontSize: 10, color: _muted),
              ),
          ],
        ),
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
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: _accent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                  ),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                onPressed: _saving ? null : _findCompany,
                                child: const Text('Find by company name or ID'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _fieldLabel('Company name'),
                            TextFormField(
                              controller: _company,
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
                            const SizedBox(height: 9),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _tradeName,
                                    enabled: canAddTrade,
                                    style: inputStyle,
                                    cursorColor: _accent,
                                    onChanged: (_) {
                                      if (_tradeNameError != null) {
                                        setState(() => _tradeNameError = null);
                                      }
                                    },
                                    onSubmitted: (_) => _addTradeByName(),
                                    decoration: _decoration(
                                      hint: 'Another trade',
                                    ).copyWith(errorText: _tradeNameError),
                                  ),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: _accent,
                                    textStyle: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: canAddTrade
                                      ? _addTradeByName
                                      : null,
                                  child: const Text('Add'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _fieldLabel('Works under'),
                            InputDecorator(
                              decoration: _decoration(),
                              child: Text(
                                widget.companyName.isEmpty
                                    ? 'Project owner’s company'
                                    : widget.companyName,
                                style: inputStyle,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _fieldLabel('Contractor type'),
                            InputDecorator(
                              decoration: _decoration(readOnly: true),
                              child: Text(
                                'Subcontractor',
                                style: TextStyle(fontSize: 13, color: _muted),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(5, 14, 5, 12),
                              child: Text(
                                'Invite the company admin next.',
                                style: TextStyle(fontSize: 10, color: _muted),
                              ),
                            ),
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
                  onPressed: canSelectTrade ? _saveCompany : null,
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
