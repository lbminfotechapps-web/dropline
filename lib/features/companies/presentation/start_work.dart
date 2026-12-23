import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:dropline/features/project_setup/presentation/pages/project_setup_pages.dart';
import 'package:go_router/go_router.dart';

class StartWorkPage extends StatelessWidget {
  const StartWorkPage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'PlasterCo',
    this.onStartWork,
    this.onHandovers,
    this.onDrawings,
    this.onMyReports,
  });

  final String projectId;
  final String companyId;
  final String projectName;
  final String companyName;
  final VoidCallback? onStartWork;
  final VoidCallback? onHandovers;
  final VoidCallback? onDrawings;
  final VoidCallback? onMyReports;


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
            Widget menuItem(
              String title,
              String subtitle, {
              IconData? icon,
              VoidCallback? onTap,
            }) => Padding(
              padding: EdgeInsets.only(bottom: 5 * s),
              child: Material(
                color: context.appColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7 * s),
                  side: BorderSide(color: context.appColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7 * s,
                      vertical: 6 * s,
                    ),
                    child: Row(
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            color: context.appColors.textSecondary,
                            size: 13 * s,
                          ),
                          SizedBox(width: 5 * s),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              label(title, size: 8, bold: true),
                              SizedBox(height: 2 * s),
                              label(
                                subtitle,
                                size: 6,
                                color: context.appColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 5 * s),
                        Icon(
                          Icons.chevron_right,
                          color: context.appColors.textSecondary,
                          size: 13 * s,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(10 * s, 10 * s, 10 * s, 7 * s),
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
                            child: label(projectName, size: 12, bold: true),
                          ),
                        ],
                      ),
                      SizedBox(height: 10 * s),
                      label(
                        'Business · $companyName · Admin',
                        size: 6.5,
                        color: context.appColors.textSecondary,
                      ),
                      SizedBox(height: 11 * s),
                      menuItem(
                        'Handovers',
                        'Areas, companies and progress',
                        icon: Icons.account_tree_outlined,
                          onTap: () => context.push(
                  Uri(
                    path: AppRouter.projectHome,
                    // queryParameters: {
                    //   'projectName': project.projectName,
                    //   'projectType': project.projectType,
                    //   'projectId': project.projectId,
                    //   'companyId': project.companyId,
                    //   'companyName': project.companyName,
                    // },
                  ).toString(),
                ),
                      ),

                      menuItem(
                        'Drawings',
                        'Open project drawings',
                        icon: Icons.description_outlined,
                        onTap: onDrawings,
                      ),
                      menuItem(
                        'My reports',
                        'Project photos, notes and audio',
                        icon: Icons.article_outlined,
                        onTap: onMyReports,
                      ),
                      menuItem(
                        'Project setup',
                        'Companies & people · Your team',
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => ProjectSetupPage(
                              projectId: projectId,
                              companyId: companyId,
                              projectName: projectName,
                              companyName: companyName,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      const Spacer(),
                      SizedBox(
                        height: 27 * s,
                        child: FilledButton(
                          onPressed: onStartWork,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: context.appColors.buttonPrimary,
                            foregroundColor: context.appColors.buttonText,
                            disabledBackgroundColor: context.appColors.buttonPrimary,
                            disabledForegroundColor: context.backgroundColor(
                              context.appColors.buttonText,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7 * s),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.access_time, size: 11 * s),
                              SizedBox(width: 4 * s),
                              label(
                                'Start work',
                                color: context.appColors.buttonText,
                                bold: true,
                              ),
                            ],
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
