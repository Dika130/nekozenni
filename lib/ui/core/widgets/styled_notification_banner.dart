import 'package:material_ui/material_ui.dart';

import '../../../data/services/notification_service.dart';
import '../theme/cyber_neko_theme.dart';
import 'mascot_avatar.dart';

/// Futuristic Cyber-Neko styled notification card shown as an in-app HUD toast
/// or interactive preview of how the scheduled Android notification looks.
class StyledNotificationBanner extends StatelessWidget {
  const StyledNotificationBanner({
    super.key,
    required this.alert,
    required this.onMarkPaid,
    required this.onDismiss,
  });

  final StyledBillAlert alert;
  final VoidCallback onMarkPaid;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            CyberNekoColors.surfaceElevated,
            Color.lerp(CyberNekoColors.surface, alert.accentColor, 0.14)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: alert.accentColor.withValues(alpha: 0.85),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: alert.accentColor.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MascotAvatar(size: 46, showStatusRing: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: alert.accentColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: alert.accentColor.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Text(
                              'NEKOZENI ALERT • ${alert.countdownLabel.toUpperCase()}',
                              style: TextStyle(
                                color: alert.accentColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: onDismiss,
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: CyberNekoColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        alert.title,
                        style: const TextStyle(
                          color: CyberNekoColors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.body,
                        style: const TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDismiss,
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: const Text('Nanti Saja'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onMarkPaid,
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: const Text('Tandai Lunas'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: alert.accentColor,
                      foregroundColor: CyberNekoColors.background,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
