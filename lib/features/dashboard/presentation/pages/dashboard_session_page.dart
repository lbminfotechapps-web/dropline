import 'dart:convert';

import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:dropline/features/punch/presentation/pages/punch_out.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardIntroFlow {
  DashboardIntroFlow(this.projectType);

  final String projectType;
  bool consumed = false;
}

class DashboardSessionPage extends StatefulWidget {
  const DashboardSessionPage({super.key, this.initialProjectFlow});

  final DashboardIntroFlow? initialProjectFlow;

  @override
  State<DashboardSessionPage> createState() => _DashboardSessionPageState();
}

class _DashboardSessionPageState extends State<DashboardSessionPage> {
  late Future<({bool active, bool personal})> _session;
  int? _version;

  @override
  void initState() {
    super.initState();
    _session = _loadSession();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = DashboardRefreshScope.versionOf(context);
    if (_version != null && _version != version) _session = _loadSession();
    _version = version;
  }

  Future<({bool active, bool personal})> _loadSession() async {
    final storage = sl<SecureStorage>();
    final userId = (await storage.getUserId()).trim();
    final punches = await storage.readPunchInResult();
    if (userId.isEmpty ||
        punches.isEmpty ||
        (punches.first.userId.trim().isNotEmpty &&
            punches.first.userId.trim() != userId)) {
      return (active: false, personal: false);
    }
    var personal = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('dashboard_selected_project_$userId');
      if (saved != null) {
        final project = jsonDecode(saved);
        if (project is Map && project['id'] == punches.first.projectId) {
          personal =
              (project['type'] as String? ?? '').trim().toLowerCase() !=
              'business';
        }
      }
    } catch (_) {
      // Clock-out remains available if the saved project type is unavailable.
    }
    return (active: true, personal: personal);
  }

  void _refresh() {
    final session = _loadSession();
    setState(() {
      _session = session;
    });
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<({bool active, bool personal})>(
        future: _session,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: const Text('Unable to load clock-in status. Retry'),
                ),
              ),
            );
          }
          final session = snapshot.requireData;
          if (session.active) {
            return PunchOutPage(
                  isPersonal: session.personal,
                  inHomeShell: true,
                  onClockedOut: _refresh,
                );
          }
          final flow = widget.initialProjectFlow;
          final initialProjectFlow = flow == null || flow.consumed
              ? null
              : flow.projectType;
          if (flow != null) flow.consumed = true;
          return DashboardPage(initialProjectFlow: initialProjectFlow);
        },
      );
}
