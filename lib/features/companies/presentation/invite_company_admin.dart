import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'dart:async';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'bloc/company_admin_bloc.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class InviteCompanyAdminPage extends StatefulWidget {
  const InviteCompanyAdminPage({
    super.key,
    this.companyId = '',
    this.projectId = '',
    this.subCompanyId = '',
    this.fld_subcom_admin_det_id = '',
    this.companyName = 'PlasterCo',
    this.projectName = 'Laxmi Gauri',
    this.title = 'Invite company admin',
    this.requireSubCompany = true,
  });

  final String companyId, projectId, subCompanyId, fld_subcom_admin_det_id;
  final String companyName;
  final String projectName;
  final String title;
  final bool requireSubCompany;

  @override
  State<InviteCompanyAdminPage> createState() => _InviteCompanyAdminPageState();
}

class _InviteCompanyAdminPageState extends State<InviteCompanyAdminPage> {
  static const _background = Color(0xFF03283B);
  static const _surface = Color(0xFF0B2E44);
  static const _border = Color(0xFF264C63);
  static const _muted = Color(0xFF80B2CD);
  static const _text = Color(0xFFE9F2F8);
  static const _primaryAccent = AppColors.primary;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: '');
  final _mobile = TextEditingController();
  final Map<String, bool> _permissions = {};
  List<Map<String, String>> _roles = [];
  List<Map<String, String>> _tasks = [];
  String? _roleId;
  bool _loadingRoles = true;
  bool _loadingTasks = false;
  String? _roleError;
  String? _taskError;
  int _taskRequest = 0;
  late final CompanyAdminBloc _adminBloc;
  StreamSubscription<CompanyAdminState>? _adminSubscription;
  bool _saving = false;
  bool _checkingMobile = false;
  bool? _registeredMobile;
  String? _mobileError;
  int _mobileRequest = 0;

  void _mobileChanged(String number) {
    final request = ++_mobileRequest;
    setState(() {
      _registeredMobile = null;
      _mobileError = null;
      _checkingMobile = number.length == 10;
    });
    if (number.length == 10) _verifyMobile(number, request);
  }

  Future<void> _verifyMobile(String number, int request) async {
    try {
      final response = await sl<Dio>().post(
        ApiClient.verifyMobileNo,
        data: FormData.fromMap({'mobile_no': number}),
      );
      final data = response.data is String ? jsonDecode(response.data as String) : response.data;
      if (data is! Map || data['status'] is! bool) throw const FormatException('Invalid verification response');
      final result = data['result'];
      if (data['status'] == true && result is! List) throw const FormatException('Invalid verification result');
      final found = result is List && data['status'] == true && result.whereType<Map>().any((user) =>
          user['fld_mobile_no']?.toString().replaceAll(RegExp(r'\D'), '') == number &&
          (user['fld_user_id']?.toString().trim().isNotEmpty ?? false) &&
          user['fld_isdeleted']?.toString() != '1');
      if (!mounted || request != _mobileRequest) return;
      setState(() { _registeredMobile = found; _checkingMobile = false; });
    } catch (_) {
      if (!mounted || request != _mobileRequest) return;
      setState(() { _checkingMobile = false; _mobileError = 'Unable to verify number. Tap to retry.'; });
    }
  }

  Future<void> _shareWhatsApp() async {
    final number = _mobile.text;
    if (_registeredMobile != false || number.length != 10) return;
    final uri = Uri.https('wa.me', '/91$number', {
      'text': 'Please register on Dropline so I can invite you to ${widget.projectName}.',
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open WhatsApp.')));
  }

  Future<void> _submitAdmin() async {
    if (_saving || _registeredMobile != true || _checkingMobile || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted) return;
      if (userId.isEmpty ||
          widget.projectId.isEmpty ||
          widget.companyId.isEmpty ||
          (widget.requireSubCompany && widget.subCompanyId.isEmpty)) {
        throw Exception(
          'Missing project or subcompany details. Reopen the subcompany from the list.',
        );
      }
      _adminBloc.add(
        InvitePeopleEvent({
          'login_user_id': userId,
          'project_id': widget.projectId,
          'company_id': widget.companyId,
          'sub_company_id': widget.subCompanyId,
          'admin_owner_name': _name.text.trim(),
          'mobile_no': _mobile.text.trim(),
          'role_id': _roleId!,
          'task_define_arr': jsonEncode([
            for (final task in _permissions.entries)
              {'task_define_id': task.key, 'flag': task.value ? 1 : 0},
          ]),
        }),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _onAdminState(CompanyAdminState state) {
    if (!mounted) return;
    if (state is InvitePeopleError) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.message)));
    } else if (state is InvitePeopleSuccess) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invitation created successfully.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _adminBloc = sl<CompanyAdminBloc>();
    _adminSubscription = _adminBloc.stream.listen(_onAdminState);
    _loadRoles();
  }

  Future<List<Map<String, String>>> _fetchOptions(
    String endpoint,
    String idKey,
    String nameKey, {
    String? roleId,
  }) async {
    final response = await DioClient().client.post(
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
    } catch (error) {
      debugPrint('Load roles failed: $error');
      if (!mounted) return;
      setState(() {
        _loadingRoles = false;
        _roleError = 'Unable to load roles';
      });
    }
  }

  Future<void> _loadTasks(String roleId) async {
    final request = ++_taskRequest;
    setState(() {
      _roleId = roleId;
      _tasks = [];
      _permissions.clear();
      _loadingTasks = true;
      _taskError = null;
    });
    try {
      final tasks = await _fetchOptions(
        ApiClient.get_role_task_define,
        'fld_role_task_define_id',
        'fld_role_task_name',
        roleId: roleId,
      );
      if (!mounted || request != _taskRequest) return;
      setState(() {
        _tasks = tasks;
        for (final task in tasks) {
          _permissions[task['id']!] = true;
        }
        _loadingTasks = false;
      });
    } catch (error) {
      debugPrint('Load role tasks failed: $error');
      if (!mounted || request != _taskRequest) return;
      setState(() {
        _loadingTasks = false;
        _taskError = 'Unable to load role tasks';
      });
    }
  }

  @override
  void dispose() {
    _adminSubscription?.cancel();
    _adminBloc.close();
    _name.dispose();
    _mobile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor(_background),
      appBar: CustomAppBar(title: widget.title),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final s = constraints.maxWidth / 210;
            Text label(
              String value, {
              double size = 7,
              Color? color,
              bool bold = false,
            }) => Text(
              value,
              style: TextStyle(
                color: color ?? context.foregroundColor(_text),
                fontSize: size * s,
                fontWeight: bold ? FontWeight.w500 : FontWeight.w500,
              ),
            );
            BoxDecoration panel() => BoxDecoration(
              color: context.surfaceColor(_surface),
              border: Border.all(color: context.borderColor(_border)),
              borderRadius: BorderRadius.circular(5 * s),
            );
            OutlineInputBorder border(Color color) => OutlineInputBorder(
              borderRadius: BorderRadius.circular(5 * s),
              borderSide: BorderSide(color: color),
            );
            Widget field(
              String title,
              TextEditingController controller, {
              bool phone = false,
            }) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label(title, size: 6.5, color: context.mutedColor(_muted)),
                SizedBox(height: 3 * s),
                TextFormField(
                  controller: controller,
                  inputFormatters: phone ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)] : null,
                  onChanged: phone ? _mobileChanged : null,
                  keyboardType: phone
                      ? TextInputType.phone
                      : TextInputType.name,
                  textCapitalization: phone
                      ? TextCapitalization.none
                      : TextCapitalization.words,
                  style: TextStyle(
                    color: context.foregroundColor(_text),
                    fontSize: 8 * s,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Required'
                      : phone && value.length != 10 ? 'Enter a 10-digit mobile number' : null,
                  decoration: InputDecoration(
                    hintText: phone ? '+91 *******88888' : 'Amit Desai',
                    hintStyle: TextStyle(
                      color: context.mutedColor(_muted).withValues(alpha: 0.55),
                      fontSize: 8 * s,
                    ),
                    filled: true,
                    fillColor: context.surfaceColor(_surface),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8 * s,
                      vertical: 8 * s,
                    ),
                    enabledBorder: border(context.borderColor(_border)),
                    focusedBorder: border(context.mutedColor(_muted)),
                    errorBorder: border(Colors.redAccent),
                    focusedErrorBorder: border(Colors.redAccent),
                  ),
                ),
              ],
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10 * s, 8 * s, 10 * s, 18 * s),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: EdgeInsets.all(8 * s),
                      decoration: panel(),
                      child: Row(
                        children: [
                          Icon(
                            Icons.apartment_outlined,
                            color: context.mutedColor(_muted),
                            size: 19 * s,
                          ),
                          SizedBox(width: 10 * s),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label(widget.companyName, size: 8, bold: true),
                                SizedBox(height: 2 * s),
                                label(
                                  widget.projectName,
                                  size: 6.5,
                                  color: context.mutedColor(_muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 11 * s),
                    field('Full name', _name),
                    SizedBox(height: 11 * s),
                    field('Mobile number', _mobile, phone: true),
                    if (_checkingMobile) label('Checking number...', color: context.mutedColor(_muted)),
                    if (_registeredMobile == true) label('Registered account found', color: context.accentColor(_primaryAccent)),
                    if (_registeredMobile == false) label('This number is not registered. Share an invitation on WhatsApp.', color: context.mutedColor(_muted)),
                    if (_mobileError != null) TextButton(onPressed: () => _mobileChanged(_mobile.text), child: Text(_mobileError!)),
                    SizedBox(height: 11 * s),
                    label('Role', size: 6.5, color: context.mutedColor(_muted)),
                    SizedBox(height: 3 * s),
                    DropdownButtonFormField<String>(
                      initialValue: _roleId,
                      isExpanded: true,
                      hint: Text(
                        _loadingRoles ? 'Loading roles…' : 'Select role',
                        style: TextStyle(
                          color: context.foregroundColor(Colors.white),
                        ),
                      ),
                      validator: (value) =>
                          value == null ? 'Select a role' : null,
                      dropdownColor: context.surfaceColor(_surface),
                      style: TextStyle(
                        color: context.foregroundColor(Colors.white),
                        fontSize: 8 * s,
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: context.mutedColor(_muted),
                        size: 13 * s,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: context.mutedColor(_muted),
                          size: 14 * s,
                        ),
                        prefixIconConstraints: BoxConstraints(minWidth: 29 * s),
                        isDense: true,
                        filled: true,
                        fillColor: context.surfaceColor(_surface),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 7 * s,
                          vertical: 8 * s,
                        ),
                        enabledBorder: border(context.borderColor(_border)),
                        focusedBorder: border(context.mutedColor(_muted)),
                      ),
                      items: _roles
                          .map(
                            (role) => DropdownMenuItem(
                              value: role['id'],
                              child: Text(
                                role['name']!,
                                style: TextStyle(
                                  color: context.foregroundColor(Colors.white),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _loadingRoles || _roles.isEmpty
                          ? null
                          : (value) {
                              if (value != null) _loadTasks(value);
                            },
                    ),
                    if (_roleError != null)
                      TextButton(
                        onPressed: _loadRoles,
                        child: Text('$_roleError · Retry'),
                      ),
                    if (!_loadingRoles && _roleError == null && _roles.isEmpty)
                      label(
                        'No roles available',
                        color: context.mutedColor(_muted),
                      ),
                    SizedBox(height: 11 * s),
                    Container(
                      padding: EdgeInsets.all(11 * s),
                      decoration: panel(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          label(
                            'Can manage ${widget.companyName}',
                            size: 10,
                            bold: true,
                          ),
                          SizedBox(height: 4 * s),
                          if (_loadingTasks)
                            Center(
                              child: CircularProgressIndicator(
                                color: context.foregroundColor(Colors.white),
                              ),
                            ),
                          if (_taskError != null)
                            TextButton(
                              onPressed: () => _loadTasks(_roleId!),
                              child: Text('$_taskError · Retry'),
                            ),
                          if (!_loadingTasks &&
                              _taskError == null &&
                              _tasks.isEmpty)
                            label(
                              _roleId == null
                                  ? 'Select a role to view tasks'
                                  : 'No tasks defined for this role',
                              color: context.mutedColor(_muted),
                            ),
                          for (final task in _tasks)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 4 * s),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: label(
                                      task['name']!,
                                      size: 7,
                                      color: context.mutedColor(_muted),
                                    ),
                                  ),
                                  SizedBox(width: 6 * s),
                                  SizedBox(
                                    width: 25 * s,
                                    height: 16 * s,
                                    child: FittedBox(
                                      child: Switch(
                                        value: _permissions[task['id']]!,
                                        onChanged: (value) => setState(
                                          () =>
                                              _permissions[task['id']!] = value,
                                        ),
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: _primaryAccent,
                                        inactiveThumbColor: context
                                            .foregroundColor(_text),
                                        inactiveTrackColor: context.borderColor(
                                          _border,
                                        ),
                                        trackOutlineColor:
                                            const WidgetStatePropertyAll(
                                              Colors.transparent,
                                            ),
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Divider(
                            color: context.borderColor(_border),
                            height: 17 * s,
                          ),
                          label(
                            'Access is for ${widget.companyName} on this project.',
                            size: 6.5,
                            color: context.mutedColor(_muted),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 15 * s),
                    if (_registeredMobile == false)
                      OutlinedButton.icon(onPressed: _shareWhatsApp, icon: const Icon(Icons.share), label: const Text('Share on WhatsApp')),
                    SizedBox(
                      height: 28 * s,
                      child: FilledButton(
                        onPressed:
                            _registeredMobile != true || _checkingMobile || _saving ||
                                _loadingRoles ||
                                _loadingTasks ||
                                _taskError != null ||
                                _roleError != null
                            ? null
                            : _submitAdmin,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: _primaryAccent,
                          foregroundColor: _background,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5 * s),
                          ),
                        ),
                        child: label(
                          _saving ? 'Creating…' : 'Create invite',
                          size: 8,
                          color: _background,
                          bold: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
