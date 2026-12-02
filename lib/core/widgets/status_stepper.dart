import 'package:flutter/material.dart';

import '../job_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../time_format.dart';

/// The 4-row status stepper (DESIGN.md §5): 28 dot (done = `plum` with check; current = filled with a white
/// center, `primary` when Ready; future = outline), 2 px connector, label (current 800), time on the right.
class StatusStepper extends StatelessWidget {
  const StatusStepper({super.key, required this.status, required this.timeOf});

  final JobStatus status;
  final DateTime? Function(JobStatus) timeOf;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final s in JobStatus.values)
          _Row(step: s, current: status, time: timeOf(s), last: s == JobStatus.pickedUp),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.step, required this.current, required this.time, required this.last});

  final JobStatus step;
  final JobStatus current;
  final DateTime? time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    // Picked up is the end: once there, every row is done.
    final done = step.isBefore(current) || (current == JobStatus.pickedUp && step == current);
    final isCurrent = step == current && !done;
    final reached = done || isCurrent;
    final dotColor = isCurrent && step == JobStatus.ready ? AppColors.primary : AppColors.plum;

    final Widget dot = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: reached ? dotColor : AppColors.surface,
        border: reached ? null : Border.all(color: AppColors.future, width: 2),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 18, color: AppColors.surface)
          : isCurrent
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
              ),
            )
          : null,
    );

    return SizedBox(
      height: last ? 32 : 54,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                dot,
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: step.isBefore(current) ? AppColors.plum : AppColors.future),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 32,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      step.label,
                      style: AppText.body.copyWith(
                        fontSize: 17,
                        fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                        color: reached ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ),
                  if (reached && time != null) Text(TimeFormat.day(time!), style: AppText.small.copyWith(fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
