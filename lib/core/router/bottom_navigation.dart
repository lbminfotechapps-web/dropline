import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final ValueNotifier<int> _dashboardRefresh = ValueNotifier(0);
  final WorkspaceExitController _workspaceExit = WorkspaceExitController();
  bool _clockedIn = false;
  int _sessionRequest = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clockSessionChanges.addListener(_onClockSessionChanged);
    _loadClockSession();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadClockSession();
      _dashboardRefresh.value++;
    }
  }

  Future<void> _loadClockSession() async {
    final request = ++_sessionRequest;
    try {
      final storage = sl<SecureStorage>();
      final userId = (await storage.getUserId()).trim();
      final punches = await storage.readPunchInResult();
      if (mounted && request == _sessionRequest) {
        final punchUserId = punches.isEmpty ? '' : punches.first.userId.trim();
        setState(
          () => _clockedIn =
              userId.isNotEmpty &&
              punches.isNotEmpty &&
              (punchUserId.isEmpty || punchUserId == userId),
        );
      }
    } catch (_) {
      // Keep the last known state when storage cannot be read.
    }
  }

  void _onClockSessionChanged() {
    final active = clockSessionChanges.value;
    if (active == null || !mounted) return;
    _sessionRequest++;
    setState(() => _clockedIn = active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clockSessionChanges.removeListener(_onClockSessionChanged);
    _dashboardRefresh.dispose();
    super.dispose();
  }

  static const List<_NavigationItem> _items = [
    _NavigationItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    _NavigationItem(
      icon: Icons.scatter_plot_outlined,
      selectedIcon: Icons.scatter_plot_rounded,
      label: 'Workspace',
    ),
    _NavigationItem(
      icon: Icons.folder_outlined,
      selectedIcon: Icons.folder_rounded,
      label: 'Records',
    ),
  ];

  Future<void> _onTabTapped(int index) async {
    if (widget.navigationShell.currentIndex == 1 &&
        _workspaceExit.onWorkspaceRequested != null) {
      if (!await _workspaceExit.onWorkspaceRequested!(index)) return;
      if (!mounted) return;
    }
    _navigateToTab(index);
  }

  void _navigateToTab(int index) {
    if (index == 0) _dashboardRefresh.value++;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.navigationShell.currentIndex;

    return PopScope<Object?>(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && widget.navigationShell.currentIndex != 0) {
          _onTabTapped(0);
        }
      },
      child: Scaffold(
        backgroundColor: context.appColors.background,
        body: WorkspaceExitScope(
          controller: _workspaceExit,
          goToWorkspace: () => _navigateToTab(1),
          goToDestination: _navigateToTab,
          child: DashboardRefreshScope(
            notifier: _dashboardRefresh,
            child: widget.navigationShell,
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final selected = index == currentIndex;
                final color = selected
                    ? context.appColors.primary
                    : context.appColors.textSecondary;
                return Expanded(
                  child: InkWell(
                    onTap: () => _onTabTapped(index),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 3,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? context.selectedColor(const Color(0xFF173D47))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: context.appColors.shadow,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ]
                            : const [],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (index == 0 && _clockedIn)
                            AnimatedClockIcon(color: color)
                          else
                            Icon(
                              selected ? item.selectedIcon : item.icon,
                              color: color,
                              size: 24,
                            ),
                          const SizedBox(height: 4),
                          Text(
                            item.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

final ValueNotifier<bool?> clockSessionChanges = ValueNotifier<bool?>(null);

class AnimatedClockIcon extends StatefulWidget {
  const AnimatedClockIcon({super.key, required this.color});

  final Color color;

  @override
  State<AnimatedClockIcon> createState() => _AnimatedClockIconState();
}

class _AnimatedClockIconState extends State<AnimatedClockIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _controller,
    child: Icon(Icons.schedule, color: widget.color, size: 24),
  );
}

class WorkspaceExitController {
  final List<Future<bool> Function(int)> _handlers = [];

  Future<bool> Function(int)? get onWorkspaceRequested =>
      _handlers.isEmpty ? null : _handlers.last;

  void register(Future<bool> Function(int) handler) {
    _handlers.remove(handler);
    _handlers.add(handler);
  }

  void unregister(Future<bool> Function(int) handler) =>
      _handlers.remove(handler);
}

class WorkspaceExitScope extends InheritedWidget {
  const WorkspaceExitScope({
    super.key,
    required this.controller,
    required this.goToWorkspace,
    required this.goToDestination,
    required super.child,
  });

  final WorkspaceExitController controller;
  final VoidCallback goToWorkspace;
  final void Function(int) goToDestination;

  static WorkspaceExitScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkspaceExitScope>();

  @override
  bool updateShouldNotify(WorkspaceExitScope oldWidget) =>
      controller != oldWidget.controller;
}

class WorkspaceDirectExit extends StatefulWidget {
  const WorkspaceDirectExit({super.key, required this.child});
  final Widget child;

  @override
  State<WorkspaceDirectExit> createState() => _WorkspaceDirectExitState();
}

class _WorkspaceDirectExitState extends State<WorkspaceDirectExit> {
  WorkspaceExitScope? _scope;
  late final Future<bool> Function(int) _handler = _openWorkspace;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = WorkspaceExitScope.maybeOf(context);
    if (_scope?.controller != scope?.controller) {
      _scope?.controller.unregister(_handler);
      _scope = scope;
      scope?.controller.register(_handler);
    }
  }

  Future<bool> _openWorkspace(int destination) async {
    if (destination != 1) return true;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return true;
    final scope = _scope;
    Navigator.of(context).popUntil((route) => route.isFirst);
    scope?.goToWorkspace();
    return false;
  }

  @override
  void dispose() {
    _scope?.controller.unregister(_handler);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class DashboardRefreshScope extends InheritedNotifier<ValueNotifier<int>> {
  const DashboardRefreshScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static int versionOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<DashboardRefreshScope>()
          ?.notifier
          ?.value ??
      0;
}

class _NavigationItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}
