import 'package:material_ui/material_ui.dart';

import '../../../domain/models/rank_status.dart';
import '../theme/cyber_neko_theme.dart';

class MascotAvatar extends StatelessWidget {
  const MascotAvatar({
    super.key,
    this.size = 64,
    this.rankTier,
    this.showStatusRing = true,
  });

  final double size;
  final NekoRankTier? rankTier;
  final bool showStatusRing;

  Color _ringColor() {
    switch (rankTier) {
      case NekoRankTier.s:
        return CyberNekoColors.orange;
      case NekoRankTier.a:
        return CyberNekoColors.orangeLight;
      case NekoRankTier.b:
        return CyberNekoColors.textSecondary;
      case NekoRankTier.c:
        return CyberNekoColors.warning;
      case NekoRankTier.d:
        return CyberNekoColors.danger;
      case null:
        return CyberNekoColors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ring = _ringColor();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(showStatusRing ? 2.5 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: showStatusRing
                ? LinearGradient(
                    colors: [ring, CyberNekoColors.white.withValues(alpha: 0.85)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            boxShadow: showStatusRing
                ? [
                    BoxShadow(
                      color: ring.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: ClipOval(
            child: Container(
              color: CyberNekoColors.white,
              padding: EdgeInsets.all(size * 0.08),
              child: Image.asset(
                'assets/images/nekozeni_mascot.jpg',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  color: CyberNekoColors.surfaceElevated,
                  child: Icon(
                    Icons.pets_rounded,
                    color: ring,
                    size: size * 0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (rankTier != null)
          Positioned(
            right: -4,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: ring,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: CyberNekoColors.background,
                  width: 2,
                ),
              ),
              child: Text(
                rankTier!.code,
                style: const TextStyle(
                  color: CyberNekoColors.background,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
