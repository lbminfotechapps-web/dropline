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
      backgroundColor: context.appColors.background,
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
                color: color ?? context.appColors.textPrimary,
                fontSize: size * s,
                fontWeight: bold ? FontWeight.w500 : FontWeight.w500,
                letterSpacing: .15 * s,
              ),
            );
            ButtonStyle outline() => OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: context.appColors.surface,
              side: BorderSide(color: context.appColors.border),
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
                                color: context.appColors.textSecondary,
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
                        color: context.appColors.textSecondary,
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
                            color: context.appColors.surface,
                            border: Border.all(
                              color: context.appColors.border,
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
                                color: context.appColors.textSecondary,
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
                            backgroundColor: context.appColors.buttonPrimary,
                            foregroundColor: context.appColors.buttonText,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7 * s),
                            ),
                          ),
                          child: label(
                            'Back to project',
                            color: context.appColors.buttonText,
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
