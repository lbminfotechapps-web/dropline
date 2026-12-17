import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import '../domain/entities/company_admin_entity.dart';
import '../domain/entities/multiple_company_admin_entity.dart';
import '../domain/usecase/submit_company_admin_usecase.dart';
import 'bloc/multiple_company_admin_cubit.dart';
import 'dart:convert';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'company_team_invitation.dart';

class InvitePeoplePage extends StatefulWidget {
  const InvitePeoplePage({
    super.key,
    this.onContacts,
    this.onInvited,
    this.allowMultiple = false,
    this.companyId = '',
    this.projectId = '',
    this.subCompanyId = '',
    this.companyName = 'Apex Build',
    this.projectName = 'Laxmi Gauri',
  });

  final String companyId, projectId, subCompanyId, companyName, projectName;

  final bool allowMultiple;
  final VoidCallback? onContacts;
  final ValueChanged<List<CompanyTeamMember>>? onInvited;

  @override
  State<InvitePeoplePage> createState() => _InvitePeoplePageState();
}

class _InvitePeoplePageState extends State<InvitePeoplePage> {
  static String _permissionNameKey(String name) => name
      .toLowerCase()
      .replaceAll('&', 'and')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  Color get _background => context.backgroundColor(AppColors.background);
  Color get _surface => context.surfaceColor(AppColors.surface);
  Color get _border => context.borderColor(AppColors.border);
  Color get _muted => context.mutedColor(AppColors.textSecondary);
  Color get _text => context.foregroundColor(AppColors.textPrimary);
  Color get _accent => context.accentColor(AppColors.primary);
  Color get _onAccent => WhiteAppTheme.isEnabled(context)
      ? Theme.of(context).colorScheme.onPrimary
      : AppColors.primaryText;

  final _formKey = GlobalKey<FormState>();
  final _people = [_PersonForm()];

  late final MultipleCompanyAdminCubit _submitCubit;
  bool _saving = false;

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final storage = sl<SecureStorage>();
      final userId = await storage.getUserId();
      final projectId = widget.projectId.isNotEmpty
          ? widget.projectId
          : await storage.getPunchProjectId();
      if (!mounted) return;
      final String message;
      if (_people.length == 1) {
        final person = _people.single;
        await sl<SubmitCompanyAdminUsecase>()(
          CompanyAdminRequest(
            loginUserId: userId,
            companyId: widget.companyId,
            projectId: projectId,
            subCompanyId: widget.subCompanyId,
            fld_subcom_admin_det_id: '',
            name: person.name.text.trim(),
            mobile: person.mobile,
            roleId: person.roleId!,
            tasks: person.permissions,
          ),
        );
        message = 'Invitation sent.';
      } else {
        await _submitCubit.submit(
          MultipleCompanyAdminRequest(
            loginUserId: userId,
            companyId: widget.companyId,
            projectId: projectId,
            subCompanyId: widget.subCompanyId,
            people: _people
                .map(
                  (person) => CompanyAdminPerson(
                    name: person.name.text.trim(),
                    mobile: person.mobile,
                    roleId: person.roleId!,
                    tasks: person.permissions,
                  ),
                )
                .toList(),
          ),
        );
        if (!mounted) return;
        final state = _submitCubit.state;
        if (state.error != null) throw Exception(state.error);
        if (state.result == null) return;
        message = state.result!.message;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      final members = _people
          .map(
            (person) => CompanyTeamMember(
              name: person.name.text.trim(),
              role: person.role,
            ),
          )
          .toList();
      widget.onInvited?.call(members);
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => CompanyTeamInvitationPage(
            companyId: widget.companyId,
            projectId: projectId,
            subCompanyId: widget.subCompanyId,
            companyName: widget.companyName,
            projectName: widget.projectName,
            members: members,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<Map<String, String>> _roles = [];
  bool _loadingRoles = true;
  String? _roleError;

  @override
  void initState() {
    super.initState();
    _submitCubit = sl<MultipleCompanyAdminCubit>();
    _loadRoles();
  }

  Future<List<Map<String, String>>> _fetchOptions(
    String endpoint,
    String idKey,
    String nameKey, {
    String? roleId,
  }) async {
    final response = await sl<Dio>().post(
      endpoint,
      data: roleId == null ? null : FormData.fromMap({'role_id': roleId}),
    );
    final dynamic data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    if (data is! Map) throw const FormatException('Invalid response');
    if (data['status'] != true) {
      throw Exception(data['message'] ?? 'Unable to load options');
    }
    final dynamic result = data['result'];
    if (result is! List) throw const FormatException('Invalid options list');
    final options = <String, Map<String, String>>{};
    for (final item in result) {
      if (item is! Map) throw const FormatException('Invalid option');
      final id = item[idKey]?.toString() ?? '';
      final name = item[nameKey]?.toString() ?? '';
      if (id.isNotEmpty && name.isNotEmpty) {
        options[id] = {'id': id, 'name': name};
      }
    }
    return options.values.toList();
  }

  Future<void> _loadRoles() async {
    setState(() {
      _loadingRoles = true;
      _roleError = null;
    });
    try {
      final roles = await _fetchOptions(
        ApiClient.get_role,
        'fld_role_id',
        'fld_role_name',
      );
      if (!mounted) return;
      setState(() {
        _roles = roles;
        _loadingRoles = false;
      });
      for (final role in roles) {
        if (role['name']!.trim().toLowerCase() == 'team member') {
          _loadPermissions(_people.first, role['id']!);
          break;
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingRoles = false;
        _roleError = 'Unable to load roles';
      });
    }
  }

  Future<void> _loadPermissions(_PersonForm person, String roleId) async {
    final request = ++person.request;
    setState(() {
      person.roleId = roleId;
      person.role = _roles.firstWhere((role) => role['id'] == roleId)['name']!;
      person.taskNamesById.clear();
      person.permissions.clear();
      person.loading = true;
      person.error = null;
    });
    try {
      final tasks = await _fetchOptions(
        ApiClient.get_role_task_define,
        'fld_role_task_define_id',
        'fld_role_task_name',
        roleId: roleId,
      );
      if (!mounted || person.request != request) return;
      setState(() {
        for (final task in tasks) {
          final id = task['id']!;
          final name = task['name']!;
          person.taskNamesById[id] = name;
          person.permissions[id] =
              _permissionNameKey(name) ==
              _permissionNameKey('Add photos & notes');
        }
        person.loading = false;
      });
    } catch (_) {
      if (!mounted || person.request != request) return;
      setState(() {
        person.loading = false;
        person.error = 'Unable to load permissions';
      });
    }
  }

  @override
  void dispose() {
    _submitCubit.close();
    for (final person in _people) {
      person.name.dispose();
      person.contact.dispose();
    }
    super.dispose();
  }

  Text _label(
    String text, {
    double size = 11,
    Color? color,
    FontWeight weight = FontWeight.w500,
  }) => Text(
    text,
    style: TextStyle(fontSize: size, color: color ?? _text, fontWeight: weight),
  );

  BoxDecoration get _panel => BoxDecoration(
    color: _surface,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(12),
  );

  InputDecoration _decoration([String? hint]) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: _border),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: _surface,
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: _muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: _accent)),
    );
  }

  Widget _mobileField(_PersonForm person) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 74,
        child: CountryCodePicker(
          initialSelection: 'IN',
          showFlag: false,
          dialogBackgroundColor: _surface,
          dialogTextStyle: TextStyle(color: _text),
          searchStyle: TextStyle(color: _text),
          onChanged: (country) {
            setState(() => person.dialCode = country.dialCode ?? '+91');
          },
          builder: (_) => Semantics(
            button: true,
            label: 'Country calling code',
            child: InputDecorator(
              decoration: _decoration(),
              child: Row(
                children: [
                  Expanded(child: _label(person.dialCode, size: 12)),
                  Icon(Icons.keyboard_arrow_down, size: 14, color: _text),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: TextFormField(
          controller: person.contact,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(fontSize: 13, color: _text),
          cursorColor: _accent,
          decoration: _decoration('Mobile number'),
          validator: (value) =>
              value == null || value.isEmpty ? 'Enter a mobile number' : null,
        ),
      ),
    ],
  );

  Widget _permissions(_PersonForm person) {
    final light = WhiteAppTheme.isEnabled(context);
    final divider = light ? const Color(0xFFD7E1EE) : _border;
    final String? status;
    if (person.loading) {
      status = 'Loading permissions…';
    } else if (person.error != null) {
      status = person.error;
    } else if (person.roleId != null && person.taskNamesById.isEmpty) {
      status = 'No permissions available for this role';
    } else {
      status = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Permissions'),
        const SizedBox(height: 6),
        _label('Choose what this person can do.', size: 11, color: _muted),
        const SizedBox(height: 12),
        if (status != null)
          Row(
            children: [
              Expanded(child: _label(status, color: _muted)),
              if (person.error != null)
                TextButton(
                  onPressed: () => _loadPermissions(person, person.roleId!),
                  child: const Text('Retry'),
                ),
            ],
          ),
        if (person.taskNamesById.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: light ? Colors.white : _surface,
              border: Border.all(color: divider),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                for (final (index, task)
                    in person.taskNamesById.entries.indexed) ...[
                  if (index > 0) Divider(height: 1, color: divider),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.trailing,
                    title: _label(task.value),
                    activeThumbColor: Colors.white,
                    inactiveThumbColor: Colors.white,
                    activeTrackColor: light ? const Color(0xFF214FD5) : _accent,
                    inactiveTrackColor: light
                        ? const Color(0xFFD4DBE4)
                        : _border,
                    trackOutlineColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    value: person.permissions[task.key] ?? false,
                    onChanged: _saving
                        ? null
                        : (value) => setState(
                            () => person.permissions[task.key] = value,
                          ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _personFields(_PersonForm person) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _label('Full name'),
          if (widget.onContacts != null)
            TextButton(
              onPressed: widget.onContacts,
              child: const Text('Contacts'),
            ),
        ],
      ),
      const SizedBox(height: 6),
      TextFormField(
        controller: person.name,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        style: TextStyle(fontSize: 13, color: _text),
        cursorColor: _accent,
        decoration: _decoration('e.g. Priya Desai'),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Enter a full name' : null,
      ),
      const SizedBox(height: 14),
      _label('Mobile number'),
      const SizedBox(height: 6),
      _mobileField(person),
      const SizedBox(height: 14),
      _label('Role'),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        key: ValueKey(person.roleId),
        initialValue: person.roleId,
        isExpanded: true,
        dropdownColor: _surface,
        focusColor: _surface,
        iconEnabledColor: _text,
        iconDisabledColor: _muted,
        style: TextStyle(fontSize: 13, color: _text),
        decoration: _decoration(),
        hint: _label('Select role', size: 13, color: _muted),
        disabledHint: _label(
          _loadingRoles ? 'Loading roles…' : 'No roles available',
          size: 13,
          color: _muted,
        ),
        items: [
          for (final role in _roles)
            DropdownMenuItem(
              value: role['id'],
              child: Text(
                role['name']!,
                style: TextStyle(fontSize: 13, color: _text),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: _saving || _loadingRoles || _roles.isEmpty
            ? null
            : (id) {
                if (id != null) _loadPermissions(person, id);
              },
        validator: (value) => value == null ? 'Select a role' : null,
      ),
      if (_roleError != null)
        TextButton(onPressed: _loadRoles, child: Text('$_roleError · Retry')),
      const SizedBox(height: 14),
      _permissions(person),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final canSubmit =
        !_saving &&
        !_loadingRoles &&
        _roles.isNotEmpty &&
        _people.every((person) => !person.loading && person.error == null);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        toolbarHeight: 58,
        leadingWidth: 36,
        titleSpacing: 2,
        foregroundColor: _text,
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Invite person', size: 21, weight: FontWeight.w700),
            if (widget.projectName.isNotEmpty)
              _label(widget.projectName, size: 10, color: _muted),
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
                  child: AbsorbPointer(
                    absorbing: _saving,
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: _panel,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label(
                                    widget.companyName,
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                  const SizedBox(height: 4),
                                  _label(
                                    widget.subCompanyId.isEmpty
                                        ? 'Owner’s team'
                                        : 'Company team',
                                    size: 10,
                                    color: _muted,
                                  ),
                                ],
                              ),
                            ),
                            for (final person in _people) ...[
                              const SizedBox(height: 15),
                              _personFields(person),
                            ],
                            if (widget.allowMultiple)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _people.add(_PersonForm())),
                                child: const Text('Add another person'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: canSubmit ? _submit : null,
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
                  child: Text(
                    _saving
                        ? 'Sending…'
                        : (_people.length > 1
                              ? 'Invite people 22'
                              : 'Invite person 6'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonForm {
  final name = TextEditingController();
  final contact = TextEditingController();
  String dialCode = '+91';
  String get mobile =>
      dialCode == '+91' ? contact.text : '$dialCode${contact.text}';
  String role = '';
  String? roleId;
  final taskNamesById = <String, String>{};
  final permissions = <String, bool>{};
  bool loading = false;
  String? error;
  int request = 0;
}
