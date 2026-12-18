import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../data/services/notification_service.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/widgets/styled_notification_banner.dart';
import '../../state/nekozeni_controller.dart';
import '../analytics/analytics_screen.dart';
import '../bills/bills_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/history_screen.dart';
import '../quick_add/quick_add_sheet.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  StyledBillAlert? _activeAlert;
  StreamSubscription<StyledBillAlert>? _alertSub;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _alertSub = NekoNotificationService.instance.inAppAlerts.listen((alert) {
      if (!mounted) return;
      _dismissTimer?.cancel();
      setState(() => _activeAlert = alert);
      _dismissTimer = Timer(const Duration(seconds: 8), () {
        if (mounted) setState(() => _activeAlert = null);
      });
    });
  }

  @override
  void dispose() {
    _alertSub?.cancel();
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: CyberNekoColors.orange),
            ),
          );
        }

        final pages = [
          DashboardScreen(
            controller: widget.controller,
            onNavigateToTab: (idx) => setState(() => _currentIndex = idx),
          ),
          HistoryScreen(controller: widget.controller),
          AnalyticsScreen(controller: widget.controller),
          BillsAndMenuScreen(controller: widget.controller),
        ];

        return Stack(
          children: [
            Scaffold(
              body: IndexedStack(
                index: _currentIndex,
                children: pages,
              ),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerDocked,
              floatingActionButton: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: CyberNekoColors.orange.withValues(alpha: 0.45),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: FloatingActionButton(
                  onPressed: () => QuickAddSheet.show(
                    context,
                    controller: widget.controller,
                  ),
                  backgroundColor: CyberNekoColors.orange,
                  foregroundColor: CyberNekoColors.background,
                  elevation: 0,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add_rounded, size: 30),
                ),
              ),
              bottomNavigationBar: BottomAppBar(
                color: CyberNekoColors.surface,
                surfaceTintColor: Colors.transparent,
                shape: const CircularNotchedRectangle(),
                notchMargin: 8,
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavItem(
                      icon: Icons.dashboard_rounded,
                      label: 'Home',
                      selected: _currentIndex == 0,
                      onTap: () => setState(() => _currentIndex = 0),
                    ),
                    _NavItem(
                      icon: Icons.receipt_long_rounded,
                      label: 'Riwayat',
                      selected: _currentIndex == 1,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                    const SizedBox(width: 44), // Space for center FAB
                    _NavItem(
                      icon: Icons.pie_chart_rounded,
                      label: 'Statistik',
                      selected: _currentIndex == 2,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    _NavItem(
                      icon: Icons.notifications_active_rounded,
                      label: 'Tagihan',
                      selected: _currentIndex == 3,
                      badgeCount: widget.controller.upcomingUrgentBills.length,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                  ],
                ),
              ),
            ),

            // Floating Cyber-Neko Styled Notification Overlay
            if (_activeAlert != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 0,
                right: 0,
                child: Material(
                  color: Colors.transparent,
                  child: StyledNotificationBanner(
                    alert: _activeAlert!,
                    onMarkPaid: () async {
                      final billId = _activeAlert!.billId;
                      setState(() => _activeAlert = null);
                      await widget.controller.markBillAsPaid(billId);
                    },
                    onDismiss: () => setState(() => _activeAlert = null),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? CyberNekoColors.orange : CyberNekoColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 22),
                if (badgeCount > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: CyberNekoColors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: CyberNekoColors.background,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
