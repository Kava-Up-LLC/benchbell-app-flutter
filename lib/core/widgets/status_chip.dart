import 'package:flutter/material.dart';

import '../job_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The round status chip with its 8 px dot (DESIGN.md §5): Received · In progress · **Ready** · Picked up.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final JobStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: ShapeDecoration(color: status.chipBackground, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: status.chipDot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(status.label, style: AppText.chip.copyWith(color: status.chipText)),
        ],
      ),
    );
  }
}

/// The filter chips row: "All · 6", "Received · 2"… 36 high; selected = `plum` fill, white text. Scrolls
/// sideways (DESIGN.md §5). [selected] null = All.
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.counts, required this.selected, required this.onSelect});

  final Map<String, int> counts;
  final JobStatus? selected;
  final ValueChanged<JobStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget chip(JobStatus? s) {
      final on = s == selected;
      final label = '${s?.label ?? 'All'} · ${counts[s?.wire ?? 'all'] ?? 0}';
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          key: Key('filter_${s?.wire ?? 'all'}'),
          onTap: () => onSelect(s),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: ShapeDecoration(
              color: on ? AppColors.plum : AppColors.surface,
              shape: StadiumBorder(side: on ? BorderSide.none : const BorderSide(color: AppColors.line, width: 1.5)),
            ),
            child: Text(
              label,
              style: AppText.chip.copyWith(fontSize: 15, color: on ? AppColors.surface : AppColors.ink),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [chip(null), for (final s in JobStatus.values) chip(s)],
      ),
    );
  }
}
