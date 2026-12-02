import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_services.dart';
import '../../../core/job_code.dart';
import '../../../core/job_status.dart';
import '../../../core/poller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/status_stepper.dart';
import '../../../core/widgets/ticket_card.dart';
import '../data/job.dart';
import '../job_detail_controller.dart';
import '../step_message.dart';

/// One job (HU-04, design/screens/08): item, "problem · customer", the stepper with times, who was notified,
/// the reminder note, the ticket again (to show it to the customer), and the next-step button.
class JobDetailView extends StatefulWidget {
  const JobDetailView({super.key, required this.services, required this.job});

  final AppServices services;
  final Job job;

  @override
  State<JobDetailView> createState() => _JobDetailViewState();
}

class _JobDetailViewState extends State<JobDetailView> {
  late final _controller = JobDetailController(
    jobs: widget.services.jobs,
    analytics: widget.services.analytics,
    job: widget.job,
  );
  late final _poller = Poller(
    onTick: _controller.refresh,
    isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? false),
  );

  @override
  void initState() {
    super.initState();
    _controller.refresh();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final r = await _controller.advance();
    if (r == null || !mounted) return;
    if (r.moved && r.job.status == JobStatus.ready) HapticFeedback.lightImpact();
    final m = stepMessage(r);
    if (m != null) showDarkSnackbar(context, bold: m.bold, rest: m.rest, aboveTabBar: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final job = _controller.job;
            final next = job.status.next;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NavHeader(title: 'Job ${JobCode.format(job.code)}'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      if (_controller.failure != null) ...[
                        AlertBanner(failure: _controller.failure!, onRetry: _controller.load),
                        const SizedBox(height: 14),
                      ],
                      Text(job.item, style: AppText.title.copyWith(fontSize: 26)),
                      const SizedBox(height: 4),
                      Text(
                        '${job.problem} · ${job.customerName}',
                        style: AppText.paragraph.copyWith(fontSize: 16, height: 1.3),
                      ),
                      const SizedBox(height: 18),
                      SurfaceCard(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                        child: StatusStepper(status: job.status, timeOf: job.timeOf),
                      ),
                      const SizedBox(height: 12),
                      SurfaceCard(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        child: Column(
                          children: [
                            if (job.notifiedAt != null) ...[
                              _InfoRow(
                                icon: Icons.notifications_none_rounded,
                                iconColor: AppColors.primary,
                                text: '${job.customerName} was notified',
                                bold: true,
                                trailing: TimeFormat.time(job.notifiedAt!),
                              ),
                              const SizedBox(height: 12),
                            ] else if (job.status == JobStatus.ready || job.status == JobStatus.pickedUp) ...[
                              _InfoRow(
                                icon: Icons.notifications_off_outlined,
                                iconColor: AppColors.muted,
                                text: job.followersCount == 0
                                    ? 'Nobody followed this job when it was ready'
                                    : "The notification couldn't be sent",
                              ),
                              const SizedBox(height: 12),
                            ] else ...[
                              _InfoRow(
                                icon: Icons.person_outline_rounded,
                                iconColor: AppColors.muted,
                                text: job.followersCount == 0
                                    ? 'Nobody follows this job yet'
                                    : '${job.customerName} follows this job',
                              ),
                              const SizedBox(height: 12),
                            ],
                            const _InfoRow(
                              icon: Icons.schedule_rounded,
                              iconColor: AppColors.muted,
                              text: "One reminder if it's not picked up in 3 days",
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text('Ticket', style: AppText.label.copyWith(color: AppColors.muted)),
                      const SizedBox(height: 10),
                      TicketCard(
                        shopName: widget.services.store.shopName ?? '',
                        title: '${job.item} · ${job.customerName}',
                        problem: job.problem,
                        code: job.code,
                      ),
                    ],
                  ),
                ),
                if (next != null)
                  BottomAction(
                    child: PrimaryButton(
                      key: const Key('detail_next'),
                      label: job.status.nextAction!,
                      icon: switch (job.status) {
                        JobStatus.inProgress => Icons.notifications_none_rounded,
                        JobStatus.ready => Icons.check_rounded,
                        _ => Icons.arrow_forward_rounded,
                      },
                      color: job.status == JobStatus.inProgress ? AppColors.primary : AppColors.plum,
                      busy: _controller.moving,
                      onPressed: _next,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.iconColor, required this.text, this.bold = false, this.trailing});

  final IconData icon;
  final Color iconColor;
  final String text;
  final bool bold;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: bold
                ? AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w700)
                : AppText.paragraph.copyWith(fontSize: 16, height: 1.35),
          ),
        ),
        if (trailing != null) Text(trailing!, style: AppText.small.copyWith(fontSize: 15)),
      ],
    );
  }
}
