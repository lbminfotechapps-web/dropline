import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';

import '../../domain/entity/project_submission.dart';
import '../../domain/usecase/submit_project_usecase.dart';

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
  bool _business = true;
  bool _isSubmitting = false;
  final _companyFocus = FocusNode();

  @override
  void dispose() {
    _project.dispose();
    _company.dispose();
    _companyFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final projectName = _project.text.trim();
    final projectType = _business ? 'Business' : 'Personal';
    final companyName = _business ? _company.text.trim() : '';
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
          newCompanyName: companyName,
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

      Navigator.of(context).pop(response.result.first);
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
              FocusNode? focus,
            }) => TextFormField(
              controller: controller,
              readOnly: _isSubmitting,
              focusNode: focus,
              style: TextStyle(
                color: context.foregroundColor(const Color(0xFFE4EFF5)),
                fontSize: 7 * s,
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
              decoration: InputDecoration(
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
                          SizedBox(height: 10 * s),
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
                          SizedBox(height: 10 * s),
                        ],
                        label('Project name', bold: true),
                        SizedBox(height: 3 * s),
                        field(_project),
                        if (_business) ...[
                          SizedBox(height: 15 * s),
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
                                    borderRadius: BorderRadius.circular(5 * s),
                                  ),
                                  child: label(
                                    'Create a new company',
                                    color: context.foregroundColor(
                                      const Color(0xFFE4EFF5),
                                    ),
                                    size: 7,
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
                                      : _companyFocus.requestFocus,
                                  child: label(
                                    '+ New',
                                    color: _primaryAccent,
                                    bold: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10 * s),
                          label('New company name', bold: true),
                          SizedBox(height: 3 * s),
                          field(_company, focus: _companyFocus),
                          SizedBox(height: 16 * s),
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
                          SizedBox(height: 24 * s),
                          label(
                            'An existing company can be selected by its name or\nDropline ID.',
                          ),
                        ],
                        SizedBox(height: 30 * s),
                        const Spacer(),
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
