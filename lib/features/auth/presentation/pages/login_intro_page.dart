import 'dart:async';

import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/features/dashboard/presentation/pages/dashboard_session_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LoginIntroPage extends StatefulWidget {
  const LoginIntroPage({super.key});

  @override
  State<LoginIntroPage> createState() => _LoginIntroPageState();
}

class _LoginIntroPageState extends State<LoginIntroPage> {
  final PageController _pageController = PageController();
  int _page = 0;
  int _highlight = 0;
  Timer? _timer;
  Timer? _slideTimer;

  static const _pages = [
    _IntroData(
      'Personal',
      'For your own work records.',
      'Share only what you choose.',
      [
        _Feature(
          Icons.access_time_rounded,
          'Time & work evidence',
          'Track your time. Save photos and notes as work evidence.',
        ),
        _Feature(
          Icons.description_outlined,
          'Details & work certificates',
          'Keep your personal details and certificates in one place.',
        ),
        _Feature(
          Icons.sell_outlined,
          'Rates & earnings',
          'Define your rates and keep track of your earnings.',
        ),
      ],
    ),
    _IntroData(
      'Business',
      'All Personal features, plus team tools.',
      'Easy to share. Easy to trace.',
      [
        _Feature(
          Icons.account_tree_outlined,
          'Areas',
          'Record work in its exact location.',
        ),
        _Feature(
          Icons.sell_outlined,
          'Categories & events',
          'Guide the team to record the right details.',
        ),
        _Feature(
          Icons.groups_outlined,
          'Companies & team members',
          'Invite companies and people to work together.',
        ),
      ],
    ),
    _IntroData(
      'Ready to get started?',
      'Your work, all in one place.',
      'You are ready to go.',
      [
        _Feature(
          Icons.schedule_rounded,
          'Track your work',
          'Keep your time and work records together.',
        ),
        _Feature(
          Icons.folder_open_outlined,
          'Stay organised',
          'Find your details and documents when you need them.',
        ),
        _Feature(
          Icons.people_outline_rounded,
          'Work together',
          'Connect with your team and share your work.',
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => _highlight = (_highlight + 1) % 3);
    });
    _restartSlideTimer();
  }

  void _restartSlideTimer() {
    _slideTimer?.cancel();
    _slideTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_pageController.hasClients || _page == _pages.length - 1)
        return;
      _pageController.animateToPage(
        (_page + 1) % _pages.length,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      context.go(AppRouter.dashboard);
    } else {
      _restartSlideTimer();
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (notification) {
            if (notification.dragDetails != null) _restartSlideTimer();
            return false;
          },
          child: PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (index) => setState(() {
              _page = index;
              _highlight = 0;
            }),
            itemBuilder: (context, pageIndex) {
              final data = _pages[pageIndex];
              return LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 20,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 40,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Image.asset(
                                  'assets/images/app_logo-light.jpeg',
                                  height: 40,
                                  fit: BoxFit.contain,
                                ),
                                const Spacer(),
                                Text(
                                  '${pageIndex + 1} / ${_pages.length}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: colors.textSecondary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 34),
                            if (pageIndex == _pages.length - 1) ...[
                              Text(
                                'Get started',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Choose your project type.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: colors.textSecondary),
                              ),
                              const SizedBox(height: 48),
                              _projectChoice(
                                Icons.person_outline_rounded,
                                'Personal',
                                'For your own work records.',
                              ),
                              const SizedBox(height: 20),
                              _projectChoice(
                                Icons.people_outline_rounded,
                                'Business',
                                'For companies and teams.',
                              ),
                              const SizedBox(height: 70),
                              Center(
                                child: Text(
                                  'Your work. Your team. Your choice.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: colors.textSecondary),
                                ),
                              ),
                              const Spacer(),
                            ] else ...[
                              Text(
                                data.title,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(color: colors.textPrimary),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                data.subtitle,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: colors.textSecondary),
                              ),
                              const SizedBox(height: 20),
                              for (
                                var i = 0;
                                i < data.features.length;
                                i++
                              ) ...[
                                if (i > 0) const SizedBox(height: 14),
                                _featureCard(data.features[i], i == _highlight),
                              ],
                              const SizedBox(height: 30),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 15,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: colors.primary,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        data.message,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: colors.textPrimary,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 32),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton(
                                  onPressed: _next,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: colors.buttonPrimary,
                                    foregroundColor: colors.buttonText,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Text(
                                        pageIndex == _pages.length - 1
                                            ? 'Get started'
                                            : 'Next',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: colors.buttonText,
                                            ),
                                      ),
                                      const Align(
                                        alignment: Alignment.centerRight,
                                        child: Icon(
                                          Icons.chevron_right_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                _pages.length,
                                (index) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: index == _page ? 10 : 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: index == _page
                                        ? colors.primary
                                        : colors.border,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _projectChoice(IconData icon, String title, String description) {
    final colors = context.appColors;
    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () =>
            context.go(AppRouter.dashboard, extra: DashboardIntroFlow(title)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureCard(_Feature feature, bool highlighted) {
    final colors = context.appColors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted ? colors.primarySoft : colors.cardBackground,
        border: Border.all(
          color: highlighted ? colors.primaryBorder : colors.border,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(feature.icon, color: colors.iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  feature.description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroData {
  const _IntroData(this.title, this.subtitle, this.message, this.features);
  final String title, subtitle, message;
  final List<_Feature> features;
}

class _Feature {
  const _Feature(this.icon, this.title, this.description);
  final IconData icon;
  final String title, description;
}
