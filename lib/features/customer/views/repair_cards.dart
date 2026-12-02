import 'package:flutter/material.dart';

import '../../../core/job_code.dart';
import '../../../core/job_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/status_stepper.dart';
import '../data/public_job.dart';

/// One followed repair on My repairs. Ready swaps to the raspberry Ready card above the stepper
/// (design/screens/11 → 12), with a 200 ms cross-fade (DESIGN.md §7).
class RepairEntry extends StatelessWidget {
  const RepairEntry({super.key, required this.job});

  final PublicJob job;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: job.status == JobStatus.ready
          ? Column(
              key: ValueKey('ready_${job.id}'),
              children: [
                ReadyCard(job: job),
                const SizedBox(height: 12),
                SurfaceCard(
                  radius: 24,
                  child: StatusStepper(status: job.status, timeOf: job.timeOf),
                ),
              ],
            )
          : RepairCard(key: ValueKey('card_${job.id}_${job.status.wire}'), job: job),
    );
  }
}

/// Shop + code · item · problem · the stepper (design/screens/11).
class RepairCard extends StatelessWidget {
  const RepairCard({super.key, required this.job});

  final PublicJob job;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(job.shopName, style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              Text(JobCode.format(job.code), style: AppText.cardCode.copyWith(fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          Text(job.item, style: AppText.title.copyWith(fontSize: 24)),
          const SizedBox(height: 2),
          Text(job.problem, style: AppText.paragraph.copyWith(fontSize: 16, height: 1.3)),
          const SizedBox(height: 18),
          StatusStepper(status: job.status, timeOf: job.timeOf),
        ],
      ),
    );
  }
}

/// The raspberry "Ready for pickup" card (DESIGN.md §5, design/screens/12). The key moment, customer side.
class ReadyCard extends StatelessWidget {
  const ReadyCard({super.key, required this.job});

  final PublicJob job;

  @override
  Widget build(BuildContext context) {
    const white = AppColors.surface;
    return Container(
      key: Key('ready_card_${job.id}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.readyShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: white.withValues(alpha: 0.18), shape: BoxShape.circle),
                child: const Icon(Icons.notifications_none_rounded, size: 26, color: white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ready for pickup', style: AppText.title.copyWith(color: white)),
                    if (job.readyAt != null)
                      Text(
                        'Since ${TimeFormat.short(job.readyAt!)}',
                        style: AppText.small.copyWith(color: white, fontSize: 15),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Your '),
                TextSpan(
                  text: job.item,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: ' is ready at '),
                TextSpan(
                  text: job.shopName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: '. Bring your ticket ${JobCode.format(job.code)}.'),
              ],
            ),
            style: AppText.paragraph.copyWith(color: white, fontSize: 17, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// "+ Follow another repair": a white pill with a dashed `line` outline (design/screens/11).
class DashedPillButton extends StatelessWidget {
  const DashedPillButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedStadium(),
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.7),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: SizedBox(
            height: 50,
            width: double.infinity,
            child: Center(
              child: Text(label, style: AppText.button.copyWith(color: AppColors.ink, fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedStadium extends CustomPainter {
  const _DashedStadium();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.future
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
