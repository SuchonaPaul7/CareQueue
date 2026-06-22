import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  int _locationToIndex(String location) {
    if (location.startsWith('/admin/doctors')) return 1;
    if (location.startsWith('/admin/schedule')) return 2;
    if (location.startsWith('/admin/appointments')) return 3;
    if (location.startsWith('/admin/chat')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0: context.go('/admin'); break;
      case 1: context.go('/admin/doctors'); break;
      case 2: context.go('/admin/schedule'); break;
      case 3: context.go('/admin/appointments'); break;
      case 4: context.go('/admin/chat'); break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _locationToIndex(location);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, currentMode, _) {

        return Scaffold(
          backgroundColor: AppTheme.bgPage,
          body: child,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
            ),
            child: SafeArea(
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _NavItem(icon: Icons.dashboard_rounded, label: 'Home', index: 0, current: currentIndex, onTap: _onTap),
                    _NavItem(icon: Icons.people_alt_rounded, label: 'Doctors', index: 1, current: currentIndex, onTap: _onTap),
                    _NavItem(icon: Icons.calendar_month_rounded, label: 'Schedule', index: 2, current: currentIndex, onTap: _onTap),
                    _NavItem(icon: Icons.event_note_rounded, label: 'Bookings', index: 3, current: currentIndex, onTap: _onTap),
                    _NavItem(icon: Icons.chat_bubble_rounded, label: 'Live Chat', index: 4, current: currentIndex, onTap: _onTap),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int current;
  final void Function(BuildContext, int) onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = index == current;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(context, index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primary.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 22,
                color: isActive ? AppTheme.primary : AppTheme.textHint,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? AppTheme.primary : AppTheme.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}