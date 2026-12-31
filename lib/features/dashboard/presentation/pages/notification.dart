import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';

class NotificationPage extends StatelessWidget {
  final String loginUserId;

  const NotificationPage({super.key, required this.loginUserId});

  void _refreshNotifications(BuildContext context) {
    context.read<DashboardBloc>().add(
      NotificationEvent(loginUserId: loginUserId),
    );
  }

  Future<void> _onRefresh(BuildContext context) async {
    final bloc = context.read<DashboardBloc>();

    if (bloc.state.notificationStatus == DashboardStatus.loading) {
      await bloc.stream.firstWhere(
        (state) =>
            state.notificationStatus == DashboardStatus.success ||
            state.notificationStatus == DashboardStatus.failure,
      );

      return;
    }

    final completed = bloc.stream.firstWhere(
      (state) =>
          state.notificationStatus == DashboardStatus.success ||
          state.notificationStatus == DashboardStatus.failure,
    );

    bloc.add(NotificationEvent(loginUserId: loginUserId));

    await completed;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.background,

      appBar: CustomAppBar(
        title: 'Notifications',
        actions: [
          IconButton(
            tooltip: 'Refresh notifications',
            color: colors.iconColor,
            onPressed: () {
              _refreshNotifications(context);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: BlocBuilder<DashboardBloc, DashboardState>(
        buildWhen: (previous, current) {
          return previous.notificationStatus != current.notificationStatus ||
              previous.notificationResponseEntity !=
                  current.notificationResponseEntity ||
              previous.notificationErrorMessage !=
                  current.notificationErrorMessage;
        },

        builder: (context, state) {
          final notifications = state.notificationResponseEntity?.result ?? [];

          // Initial loading.
          if (state.notificationStatus == DashboardStatus.loading &&
              notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          // API error.
          if (state.notificationStatus == DashboardStatus.failure &&
              notifications.isEmpty) {
            return _buildErrorView(context, state.notificationErrorMessage);
          }

          // Empty notification list.
          if (notifications.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _onRefresh(context),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.20),
                  _buildEmptyView(context),
                ],
              ),
            );
          }

          return Column(
            children: [
              if (state.notificationStatus == DashboardStatus.loading)
                const LinearProgressIndicator(minHeight: 2),

              if (state.notificationStatus == DashboardStatus.failure)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    state.notificationErrorMessage,
                    style: TextStyle(color: colors.error),
                  ),
                ),

              // // Notification count header.
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),

              //   child: Row(
              //     children: [
              //       Text(
              //         'Recent Notifications',
              //         style: TextStyle(
              //           color: colors.onSurface,
              //           fontSize: 15,
              //           fontWeight: FontWeight.w700,
              //         ),
              //       ),

              //       const Spacer(),

              //       Container(
              //         padding: const EdgeInsets.symmetric(
              //           horizontal: 12,
              //           vertical: 6,
              //         ),

              //         decoration: BoxDecoration(
              //           color: colors.primaryContainer,
              //           borderRadius: BorderRadius.circular(20),
              //         ),

              //         child: Text(
              //           '${notifications.length} Total',
              //           style: TextStyle(
              //             color: colors.onPrimaryContainer,
              //             fontSize: 12,
              //             fontWeight: FontWeight.w600,
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _onRefresh(context),

                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),

                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),

                    itemCount: notifications.length,

                    separatorBuilder: (_, _) {
                      return const SizedBox(height: 12);
                    },

                    itemBuilder: (context, index) {
                      final item = notifications[index];

                      return _buildNotificationCard(
                        context: context,
                        title: item.title.toString(),
                        message: item.message.toString(),
                        from: item.sendFrom.toString(),
                        date: item.date.toString(),
                        time: item.time.toString(),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard({
    required BuildContext context,
    required String title,
    required String message,
    required String from,
    required String date,
    required String time,
  }) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: colors.cardBackground,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: colors.border),

        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            height: 46,
            width: 46,

            decoration: BoxDecoration(
              color: colors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),

            child: Icon(
              Icons.notifications_active_outlined,
              color: colors.iconColor,
              size: 24,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title.isEmpty ? 'Notification' : title,

                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: colors.textSecondary,
                  ),
                ),

                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    text: 'From : ',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: colors.textSecondary,
                    ),
                    children: [
                      TextSpan(
                        text: from,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: colors.primary,
                    ),

                    const SizedBox(width: 5),

                    Expanded(
                      child: Text(
                        '$time | $date',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.all(24),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Container(
            height: 100,
            width: 100,

            decoration: BoxDecoration(
              color: colors.primarySoft,
              shape: BoxShape.circle,
            ),

            child: Icon(
              Icons.notifications_none_rounded,
              size: 48,
              color: colors.iconColor,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'No Notifications',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "You're all caught up!\n"
            'New notifications will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: () {
              _refreshNotifications(context);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, String message) {
    final colors = context.appColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(Icons.error_outline_rounded, size: 60, color: colors.error),

            const SizedBox(height: 16),

            Text(
              'Unable to load notifications',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary),
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: () {
                _refreshNotifications(context);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
