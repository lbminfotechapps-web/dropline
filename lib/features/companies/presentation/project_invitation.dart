import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// The recipient's project invitation. Returns true on accept, false on decline.
class ProjectInvitationPage extends StatelessWidget {
  const ProjectInvitationPage({
    super.key,
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'PlasterCo',
    this.projectType = 'Business',
    this.role = 'Admin',
    this.permissions = 'Manage own team · Send and review handovers',
    this.inviterName = 'Suresh',
    this.inviterCompany = 'Apex Build',
    this.onAccept,
    this.onDecline,
  });

  final String projectName;
  final String companyName;
  final String projectType;
  final String role;
  final String permissions;
  final String inviterName;
  final String inviterCompany;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;


  @override
  Widget build(BuildContext context) {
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
            Widget card(String title, String value) => Container(
              margin: EdgeInsets.only(bottom: 5 * s),
              padding: EdgeInsets.symmetric(horizontal: 7 * s, vertical: 6 * s),
              decoration: BoxDecoration(
                color: context.appColors.surface,
                border: Border.all(color: context.appColors.border),
                borderRadius: BorderRadius.circular(7 * s),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label(title, size: 8, bold: true),
                  SizedBox(height: 2 * s),
                  label(value, size: 6, color: context.appColors.textSecondary),
                ],
              ),
            );

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10 * s, 8 * s, 10 * s, 9 * s),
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
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                backgroundColor: context.appColors.surface,
                                side: BorderSide(
                                  color: context.appColors.border,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6 * s),
                                ),
                              ),
                              child: Icon(
                                Icons.chevron_left,
                                color: context.appColors.textSecondary,
                                size: 13 * s,
                              ),
                            ),
                          ),
                          SizedBox(width: 7 * s),
                          Expanded(
                            child: label(
                              'Project invitation',
                              size: 12,
                              bold: true,
                            ),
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
                      card('Project', '$projectName · $projectType'),
                      card('Your company', companyName),
                      card('Your role', role),
                      card('Your permissions', permissions),
                      SizedBox(height: 5 * s),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 7 * s),
                        child: label(
                          'Invited by $inviterName · $inviterCompany',
                          size: 6,
                          color: context.appColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      const Spacer(),
                      TextButton(
                        onPressed:
                            onDecline ?? () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 5 * s),
                          minimumSize: Size(0, 20 * s),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: label(
                          'Decline invitation',
                          size: 6.5,
                          color: context.appColors.textSecondary,
                        ),
                      ),
                      SizedBox(
                        height: 27 * s,
                        child: FilledButton(
                          onPressed:
                              onAccept ?? () => Navigator.of(context).pop(true),
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: context.appColors.buttonPrimary,
                            foregroundColor: context.appColors.buttonText,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7 * s),
                            ),
                          ),
                          child: label(
                            'Accept & join',
                            bold: true,
                            color: context.appColors.buttonText,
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
