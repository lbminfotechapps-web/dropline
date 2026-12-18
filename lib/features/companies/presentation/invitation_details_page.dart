import 'package:flutter/material.dart';

import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import '../domain/entities/invite_people_entity.dart';

class InvitationDetailsPage extends StatelessWidget {
  const InvitationDetailsPage({
    super.key,
    required this.companyName,
    required this.person,
    required this.detail,
  });

  final String companyName;
  final InvitePeopleEntity person;
  final SubCompanyDetailEntity? detail;

  @override
  Widget build(BuildContext context) {
    final background = context.backgroundColor(AppColors.background);
    final surface = context.surfaceColor(AppColors.surface);
    final border = context.borderColor(AppColors.border);
    final text = context.foregroundColor(AppColors.textPrimary);
    final muted = context.mutedColor(AppColors.textSecondary);
    final accent = context.accentColor(AppColors.primary);
    final assignedTasks = person.roleTaskDetails.where((task) {
      final flag = task.taskFlag.trim().toLowerCase();
      return flag == '1' || flag == 'true';
    }).toList();

    Widget row(String label, String value) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: muted, fontSize: 13)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(color: text, fontSize: 13),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: background,
      appBar: CustomAppBar(
        title: 'Invitation',
        subtitle: detail == null || detail!.projectName.isEmpty ? null : detail!.projectName,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        if (companyName.isNotEmpty || (detail?.projectName.isNotEmpty ?? false)) Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: surface,
                            border: Border.all(color: border),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                companyName,
                                style: TextStyle(
                                  color: text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (detail?.projectName.isNotEmpty ?? false) ...[
                                const SizedBox(height: 6),
                                Text(
                                  detail!.projectName,
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          person.name,
                          style: TextStyle(
                            color: text,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          detail == null || detail!.roleName.isEmpty
                              ? 'Team member'
                              : detail!.roleName,
                          style: TextStyle(color: muted),
                        ),
                        const SizedBox(height: 14),
                        row('Status', 'Invited'),
                        row(
                          'Mobile',
                          person.mobileNo.isEmpty
                              ? 'Not available'
                              : person.mobileNo,
                        ),
                           row(
                          'Invitation Date',
                          person.invitedDate.isEmpty
                              ? 'Not available'
                              : person.invitedDate,
                        ),
                        row('Permissions', '${assignedTasks.length} selected'),
                        const SizedBox(height: 12),
                        Text(
                          'Assigned access',
                          style: TextStyle(
                            color: text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (assignedTasks.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              'No access assigned',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          )
                        else
                          for (final task in assignedTasks)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 18,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      task.roleTaskName.isEmpty
                                          ? 'Unnamed permission'
                                          : task.roleTaskName,
                                      style: TextStyle(
                                        color: text,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        const SizedBox(height: 14),
                        Text(
                          'Access starts after the person accepts their invitation.',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back to people'),
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
