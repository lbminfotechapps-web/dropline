import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';

class InvitationsPage extends StatefulWidget {
  const InvitationsPage({super.key});

  @override
  State<InvitationsPage> createState() => _InvitationsPageState();
}

class _InvitationsPageState extends State<InvitationsPage> {
  final _sent = const [
    (name: 'Alex Morgan', status: 'Pending'),
    (name: 'Sam Taylor', status: 'Accepted'),
    (name: 'Jordan Lee', status: 'Rejected'),
  ];
  final _received = <({String name, String status})>[
    (name: 'Jamie Parker', status: 'Pending'),
    (name: 'Casey Smith', status: 'Pending'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: const CustomAppBar(title: 'Invitations'),
        body: SafeArea(
          child: Column(
            children: [
              TabBar(
                labelColor: colors.primary,
                unselectedLabelColor: colors.textSecondary,
                indicatorColor: colors.primary,
                dividerColor: colors.border,
                tabs: const [
                  Tab(text: 'Sent'),
                  Tab(text: 'Received'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _sent.length,
                      itemBuilder: (context, index) {
                        final invitation = _sent[index];
                        return _invitationCard(
                          name: invitation.name,
                          status: invitation.status,
                        );
                      },
                    ),
                    ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _received.length,
                      itemBuilder: (context, index) {
                        final invitation = _received[index];
                        return _invitationCard(
                          name: invitation.name,
                          status: invitation.status,
                          received: true,
                          onDecision: (status) => setState(() {
                            _received[index] = (
                              name: invitation.name,
                              status: status,
                            );
                          }),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _invitationCard({
    required String name,
    required String status,
    bool received = false,
    ValueChanged<String>? onDecision,
  }) {
    final colors = context.appColors;
    return Card(
      color: colors.cardBackground,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              received ? 'Invited you · $status' : 'Status: $status',
              style: TextStyle(color: colors.textSecondary),
            ),
            if (received && status == 'Pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => onDecision?.call('Rejected'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.textPrimary,
                        side: BorderSide(color: colors.border),
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => onDecision?.call('Accepted'),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.buttonPrimary,
                        foregroundColor: colors.buttonText,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
