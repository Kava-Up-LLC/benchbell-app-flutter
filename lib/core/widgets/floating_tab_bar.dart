import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

const newJobButtonKey = Key('tab_new_job');

/// The shop's floating white pill (DESIGN.md §5): centered (left/right 95), bottom 22 + safe area, height 68,
/// radius 34. **Jobs** (the active `plum` pill, 48 high) · **+** (52 `primary` circle → New job).
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.onNewJob});

  final VoidCallback onNewJob;

  /// How much a scrolling list must leave free at the bottom (DESIGN.md §4).
  static const bottomSpace = 110.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 22 + MediaQuery.paddingOf(context).bottom),
      child: Center(
        child: Container(
          height: 68,
          width: 200,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(34),
            boxShadow: AppColors.shadow,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Semantics(
                label: 'Jobs',
                selected: true,
                button: true,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: const ShapeDecoration(color: AppColors.plum, shape: StadiumBorder()),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.list_rounded, size: 22, color: AppColors.surface),
                      const SizedBox(width: 8),
                      Text('Jobs', style: AppText.body.copyWith(color: AppColors.surface, fontSize: 17)),
                    ],
                  ),
                ),
              ),
              Semantics(
                label: 'New job',
                button: true,
                child: Material(
                  key: newJobButtonKey,
                  color: AppColors.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onNewJob,
                    child: const SizedBox(
                      width: 52,
                      height: 52,
                      child: Icon(Icons.add_rounded, size: 30, color: AppColors.surface),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
