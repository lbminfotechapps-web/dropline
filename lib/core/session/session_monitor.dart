import 'dart:async';

import 'package:flutter/widgets.dart';

class SessionMonitor {
  SessionMonitor(this.onCheck) {
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _startTimer();
    }
  }

  final VoidCallback onCheck;
  late final AppLifecycleListener _lifecycle;
  Timer? _sessionTimer;

  void _startTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => onCheck(),
    );
  }

  void _onLifecycle(AppLifecycleState state) {
    _sessionTimer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      onCheck();
    }
  }

  void dispose() {
    _sessionTimer?.cancel();
    _lifecycle.dispose();
  }
}
