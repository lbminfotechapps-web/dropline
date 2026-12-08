import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'invite_people.dart';
import 'start_work.dart';

class CompanyTeamMember {
  const CompanyTeamMember({
    required this.name,
    this.role = 'Team member',
    this.joined = false,
  });

  final String name;
  final String role;
  final bool joined;
}

class CompanyTeamInvitationPage extends StatelessWidget {
  const CompanyTeamInvitationPage({
    super.key,
    this.companyId = '',
    this.projectId = '',
    this.subCompanyId = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'PlasterCo',
    this.members = const [
      CompanyTeamMember(name: 'Rahul Sharma', role: 'Admin', joined: true),
      CompanyTeamMember(name: 'Manoj Kumar'),
    ],
  });

  final String companyId, projectId, subCompanyId;
  final String projectName;
  final String companyName;
  final List<CompanyTeamMember> members;

  static const _background = Color(0xFF092A3B);
  static const _surface = Color(0xFF0D3042);
  static const _border = Color(0xFF31576B);
  static const _muted = Color(0xFF8EB5C9);
  static const _text = Color(0xFFF0F4FC);
  static const _primaryAccent = AppColors.primary;

  Future<void> _share(BuildContext context, CompanyTeamMember member) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${member.name}, you are invited to $companyName on $projectName as ${member.role}.',
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Invitation details copied')));
  }

  @override
  Widget build(BuildContext context) {
    final invited = members.where((member) => !member.joined).toList();
    return Scaffold(
      backgroundColor: context.backgroundColor(_background),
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
                letterSpacing: .15 * s,
              ),
            );
            ButtonStyle outline() => OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: context.surfaceColor(_surface),
              side: BorderSide(color: context.borderColor(_border)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7 * s),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10 * s, 7 * s, 10 * s, 10 * s),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 17 * s).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 21 * s,
                            height: 22 * s,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: outline(),
                              child: Icon(
                                Icons.chevron_left,
                                color: context.mutedColor(_muted),
                                size: 13 * s,
                              ),
                            ),
                          ),
                          SizedBox(width: 7 * s),
                          Expanded(
                            child: label('Company team', size: 12, bold: true),
                          ),
                        ],
                      ),
                      SizedBox(height: 10 * s),
                      label(
                        '$projectName · $companyName',
                        size: 6.5,
                        color: context.mutedColor(_muted),
                      ),
                      SizedBox(height: 11 * s),
                      for (final member in members)
                        Container(
                          margin: EdgeInsets.only(bottom: 5 * s),
                          padding: EdgeInsets.symmetric(
                            horizontal: 7 * s,
                            vertical: 6 * s,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceColor(_surface),
                            border: Border.all(
                              color: context.borderColor(_border),
                            ),
                            borderRadius: BorderRadius.circular(7 * s),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              label(member.name, size: 8, bold: true),
                              SizedBox(height: 2 * s),
                              label(
                                '${member.role} · ${member.joined ? 'Joined' : 'Invited'}',
                                size: 6,
                                color: context.mutedColor(_muted),
                              ),
                            ],
                          ),
                        ),
                      for (final member in invited) ...[
                        SizedBox(
                          height: 28 * s,
                          child: OutlinedButton(
                            onPressed: () => _share(context, member),
                            style: outline(),
                            child: label(
                              'Share ${member.name.split(' ').first}’s invitation',
                              bold: true,
                            ),
                          ),
                        ),
                        SizedBox(height: 7 * s),
                      ],
                      SizedBox(
                        height: 28 * s,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(context).pushReplacement<void, void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => InvitePeoplePage(
                                    allowMultiple: true,
                                    companyId: companyId,
                                    projectId: projectId,
                                    subCompanyId: subCompanyId,
                                    companyName: companyName,
                                    projectName: projectName,
                                  ),
                                ),
                              ),
                          style: outline(),
                          child: label('+ Invite people', bold: true),
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      const Spacer(),
                      SizedBox(
                        height: 27 * s,
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(context).pushReplacement<void, void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => StartWorkPage(
                                    projectId: projectId,
                                    companyId: companyId,
                                    projectName: projectName,
                                    companyName: companyName,
                                  ),
                                ),
                              ),
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: _primaryAccent,
                            foregroundColor: _background,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7 * s),
                            ),
                          ),
                          child: label(
                            'Back to project',
                            color: _background,
                            bold: true,
                          ),
                        ),
                      ),
                    ],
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
