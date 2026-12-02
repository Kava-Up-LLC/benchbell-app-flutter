import 'package:flutter/material.dart';

import '../../../core/job_code.dart';
import '../../../core/job_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/job.dart';

/// A job on the Jobs tab (DESIGN.md §5, design/screens/06 + 07): code + status chip · item · "problem ·
/// customer" · time + the next-step button. After Ready: "Maria was notified · 11:42 am"; the card this phone
/// just marked Ready gets the 2 px raspberry ring.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    required this.onNext,
    this.moving = false,
    this.ringed = false,
  });

  final Job job;
  final VoidCallback onTap;
  final VoidCallback onNext;
  final bool moving;
  final bool ringed;

  String get _timeLine => switch (job.status) {
    JobStatus.received => TimeFormat.day(job.createdAt),
    JobStatus.inProgress => 'Since ${TimeFormat.short(job.startedAt ?? job.createdAt)}',
    JobStatus.ready => TimeFormat.readySince(job.readyAt ?? job.createdAt),
    JobStatus.pickedUp => 'Picked up ${TimeFormat.day(job.pickedUpAt ?? job.createdAt)}',
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ringed ? AppColors.primary : Colors.transparent, width: 2),
        boxShadow: AppColors.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('job_${job.id}'),
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(JobCode.format(job.code), style: AppText.cardCode)),
                    StatusChip(status: job.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  job.item,
                  style: AppText.item.copyWith(fontSize: 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${job.problem} · ${job.customerName}',
                  style: AppText.small.copyWith(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text(_timeLine, style: AppText.small, maxLines: 2)),
                    if (job.status.next != null) ...[
                      const SizedBox(width: 8),
                      NextStepButton(status: job.status, moving: moving, onPressed: onNext, keyId: job.id),
                    ],
                  ],
                ),
                if (job.status == JobStatus.ready && job.notifiedAt != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.notifications_none_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${job.customerName} was notified · ${TimeFormat.time(job.notifiedAt!)}',
                          style: AppText.small.copyWith(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 40-high next step (DESIGN.md §5): **Start work** / **Picked up** = 2 px `ink` outline with an arrow;
/// **Mark ready** = filled `primary` with a bell.
class NextStepButton extends StatelessWidget {
  const NextStepButton({super.key, required this.status, required this.onPressed, this.moving = false, this.keyId});

  final JobStatus status;
  final VoidCallback onPressed;
  final bool moving;
  final String? keyId;

  @override
  Widget build(BuildContext context) {
    final filled = status == JobStatus.inProgress;
    final fg = filled ? AppColors.surface : AppColors.ink;
    return SizedBox(
      height: 40,
      child: TextButton(
        key: keyId == null ? null : Key('next_$keyId'),
        onPressed: moving ? null : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: filled ? AppColors.primary : AppColors.surface,
          disabledBackgroundColor: filled ? AppColors.primary : AppColors.surface,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: StadiumBorder(side: filled ? BorderSide.none : const BorderSide(color: AppColors.ink, width: 2)),
        ),
        child: moving
            ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(filled ? Icons.notifications_none_rounded : Icons.arrow_forward_rounded, size: 19, color: fg),
                  const SizedBox(width: 8),
                  Text(status.nextAction ?? '', style: AppText.button.copyWith(color: fg, fontSize: 16)),
                ],
              ),
      ),
    );
  }
}
