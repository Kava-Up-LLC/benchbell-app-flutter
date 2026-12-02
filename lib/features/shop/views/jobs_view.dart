import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_services.dart';
import '../../../core/job_status.dart';
import '../../../core/poller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/floating_tab_bar.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/job.dart';
import '../jobs_controller.dart';
import '../step_message.dart';
import 'job_card.dart';
import 'job_detail_view.dart';

/// The shop's Jobs tab (F3, HU-04, design/screens/03, 06, 07, 14). Refreshes every 5 seconds while on screen.
class JobsView extends StatefulWidget {
  const JobsView({super.key, required this.services, required this.onNewJob});

  final AppServices services;
  final VoidCallback onNewJob;

  @override
  State<JobsView> createState() => _JobsViewState();
}

class _JobsViewState extends State<JobsView> {
  late final _controller = JobsController(
    jobs: widget.services.jobs,
    analytics: widget.services.analytics,
    shopName: widget.services.store.shopName,
  );
  late final _poller = Poller(
    onTick: _controller.refresh,
    isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? false),
  );

  @override
  void initState() {
    super.initState();
    _controller.load();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next(Job job) async {
    final r = await _controller.advance(job);
    if (r == null || !mounted) return;
    if (r.moved && r.job.status == JobStatus.ready) HapticFeedback.lightImpact();
    final m = stepMessage(r);
    if (m != null) showDarkSnackbar(context, bold: m.bold, rest: m.rest);
  }

  Future<void> _open(Job job) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JobDetailView(services: widget.services, job: job),
      ),
    );
    if (mounted) _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller;
        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TitleHeader(
                caption: 'Your shop',
                title: c.shopName,
                // The test crash for the video (spec §10). Nothing on screen mentions it.
                onTitleLongPress: widget.services.diagnostics.testCrash,
                trailing: const IconBadge(),
              ),
              if (c.loaded && !c.isEmpty) ...[
                FilterChips(counts: c.counts, selected: c.filter, onSelect: c.setFilter),
                const SizedBox(height: 14),
              ],
              Expanded(child: _body(c)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(JobsController c) {
    final banner = c.failure == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AlertBanner(failure: c.failure!, onRetry: c.load),
          );
    if (!c.loaded) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, FloatingTabBar.bottomSpace),
        children: [?banner, const SkeletonList()],
      );
    }
    if (c.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, FloatingTabBar.bottomSpace),
        children: [
          ?banner,
          const SizedBox(height: 50),
          _Empty(onNewJob: widget.onNewJob),
        ],
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: c.refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, FloatingTabBar.bottomSpace),
        itemCount: c.list.length + 1,
        separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 0 : 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return banner ??
                (c.list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Text('Nothing here right now.', textAlign: TextAlign.center, style: AppText.paragraph),
                      )
                    : const SizedBox.shrink());
          }
          final job = c.list[i - 1];
          return JobCard(
            job: job,
            moving: c.isMoving(job.id),
            ringed: c.justReady == job.id && job.status == JobStatus.ready,
            onTap: () => _open(job),
            onNext: () => _next(job),
          );
        },
      ),
    );
  }
}

/// "No jobs yet" (design/screens/03).
class _Empty extends StatelessWidget {
  const _Empty({required this.onNewJob});

  final VoidCallback onNewJob;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
          child: const Icon(Icons.confirmation_number_outlined, size: 40, color: AppColors.primary),
        ),
        const SizedBox(height: 22),
        Text('No jobs yet', style: AppText.title.copyWith(fontSize: 26)),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Add a job when a customer drops something off. They get a ticket with a code to follow it.',
            textAlign: TextAlign.center,
            style: AppText.paragraph.copyWith(fontSize: 17),
          ),
        ),
        const SizedBox(height: 22),
        PillButton(
          key: const Key('empty_new_job'),
          label: 'New job',
          icon: Icons.add_rounded,
          background: AppColors.primary,
          height: 52,
          fontSize: 17,
          onPressed: onNewJob,
        ),
      ],
    );
  }
}
