import 'dart:async';

import 'package:dropline/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LoginIntroPage extends StatefulWidget {
  const LoginIntroPage({super.key});

  @override
  State<LoginIntroPage> createState() => _LoginIntroPageState();
}

class _LoginIntroPageState extends State<LoginIntroPage> {
  static const _blue = Color(0xff1762cf);
  static const _navy = Color(0xff102c48);
  static const _muted = Color(0xff607183);
  int _page = 0;
  int _highlight = 0;
  Timer? _timer;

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
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      context.go(AppRouter.dashboard);
    } else {
      setState(() {
        _page++;
        _highlight = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _pages[_page];
    return Scaffold(
      backgroundColor: const Color(0xfffafafa),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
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
                          const Text(
                            'Dropline.Site',
                            style: TextStyle(
                              color: Color(0xff174c88),
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${_page + 1} / ${_pages.length}',
                            style: const TextStyle(
                              color: Color(0xff8799a9),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 34),
                      Text(
                        data.title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 32,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data.subtitle,
                        style: const TextStyle(color: _muted, fontSize: 15),
                      ),
                      const SizedBox(height: 20),
                      for (var i = 0; i < data.features.length; i++) ...[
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
                          color: const Color(0xffeaf2fb),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: Color(0xff376ca9),
                              size: 19,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                data.message,
                                style: const TextStyle(
                                  color: Color(0xff376ca9),
                                  fontSize: 14,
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
                            backgroundColor: _blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                _page == _pages.length - 1
                                    ? 'Get started'
                                    : 'Next',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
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
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: index == _page ? 10 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: index == _page
                                  ? _blue
                                  : const Color(0xffd2dfea),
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
        ),
      ),
    );
  }

  Widget _featureCard(_Feature feature, bool highlighted) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xffe8f3fc) : const Color(0xfffafafa),
        border: Border.all(
          color: highlighted
              ? const Color(0xffc5dffb)
              : const Color(0xffdde7ed),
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
              color: const Color(0xffe8f3fc),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(feature.icon, color: _blue, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  feature.description,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 14,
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
