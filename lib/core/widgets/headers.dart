import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'buttons.dart';

/// Pushed screens: the 44 white round back button and a centered 19/700 title (design/screens/02, 04, 05…).
class NavHeader extends StatelessWidget {
  const NavHeader({super.key, required this.title, this.onBack, this.dark = false});

  final String title;
  final VoidCallback? onBack;

  /// The scan screen: a translucent back button and a light title.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 52),
              child: Text(
                title,
                style: AppText.navTitle.copyWith(
                  color: dark ? AppColors.surface.withValues(alpha: 0.75) : AppColors.ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: RoundIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                background: dark ? AppColors.surface.withValues(alpha: 0.6) : AppColors.surface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small caption over a big title: "Your shop / Fix-It Corner", "Following 1 repair / My repairs".
class TitleHeader extends StatelessWidget {
  const TitleHeader({super.key, required this.caption, required this.title, this.trailing, this.onTitleLongPress});

  final String caption;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTitleLongPress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: GestureDetector(
              key: const Key('header_title'),
              behavior: HitTestBehavior.opaque,
              onLongPress: onTitleLongPress,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption, style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(title, style: AppText.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A 44 `primaryTint` rounded square with an icon: the wrench on the shop header and the Found card.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, this.icon = Icons.build_rounded, this.size = 44});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, size: 20, color: AppColors.primary),
    );
  }
}

/// The `primaryTint` hint box with a bell (DESIGN.md §5): "We'll notify you when it's ready. No need to call."
class HintBox extends StatelessWidget {
  const HintBox({super.key, required this.child});

  /// A Text or Text.rich in 15 `primaryDeep`.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.notifications_none_rounded, size: 18, color: AppColors.primaryDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle(
              style: AppText.paragraph.copyWith(color: AppColors.primaryDeep, fontSize: 15, height: 1.4),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// A white card with the one shadow (DESIGN.md §2 + §4).
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 22});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppColors.shadow,
      ),
      child: child,
    );
  }
}
