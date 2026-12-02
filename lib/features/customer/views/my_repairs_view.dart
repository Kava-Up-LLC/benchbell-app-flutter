import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/job_status.dart';
import '../../../core/poller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/headers.dart';
import '../data/public_job.dart';
import '../my_repairs_controller.dart';
import 'follow_view.dart';
import 'repair_cards.dart';

/// My repairs (F4, HU-05/07, design/screens/11, 12, 14): "Following N repairs", one card per job, the Ready
/// card, "+ Follow another repair". Empty: straight to Follow. Refreshes every 5 seconds while on screen.
class MyRepairsView extends StatefulWidget {
  const MyRepairsView({super.key, required this.services});

  final AppServices services;

  @override
  State<MyRepairsView> createState() => _MyRepairsViewState();
}

class _MyRepairsViewState extends State<MyRepairsView> {
  late final _controller = MyRepairsController(follows: widget.services.follows);
  late final _poller = Poller(
    onTick: _controller.refresh,
    isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? false),
  );
  bool _sentToFollow = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_emptyGoesToFollow);
    widget.services.focusedJob.addListener(_focus);
    _focus();
    _controller.load();
    _poller.start();
  }

  @override
  void dispose() {
    widget.services.focusedJob.removeListener(_focus);
    _poller.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _focus() => _controller.focus(widget.services.focusedJob.value);

  /// Nothing followed yet on the first load: open Follow a repair right away (spec §7.3).
  void _emptyGoesToFollow() {
    if (_sentToFollow || !_controller.isEmpty) return;
    _sentToFollow = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow();
    });
  }

  Future<void> _follow() async {
    final job = await Navigator.of(
      context,
    ).push<PublicJob>(MaterialPageRoute(builder: (_) => FollowView(services: widget.services)));
    if (job == null || !mounted) return;
    widget.services.focusedJob.value = job.id;
    await _controller.refresh();
    // Asked once, right after the first follow (spec §7.3).
    await widget.services.askPushOnce();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final c = _controller;
            final n = c.jobs.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TitleHeader(
                  caption: c.loaded ? 'Following $n ${n == 1 ? 'repair' : 'repairs'}' : 'Following',
                  title: 'My repairs',
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: c.refresh,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
                      children: [
                        if (c.failure != null) ...[
                          AlertBanner(failure: c.failure!, onRetry: c.load),
                          const SizedBox(height: 12),
                        ],
                        if (!c.loaded)
                          const SkeletonList()
                        else ...[
                          if (c.isEmpty) ..._empty(),
                          for (final job in c.jobs) ...[RepairEntry(job: job), const SizedBox(height: 12)],
                          if (c.jobs.any((j) => j.status.isBefore(JobStatus.ready))) ...[
                            const HintBox(child: Text("We'll notify you when it's ready. No need to call.")),
                            const SizedBox(height: 14),
                          ],
                          if (!c.isEmpty)
                            DashedPillButton(
                              key: const Key('follow_another'),
                              label: '+ Follow another repair',
                              onPressed: _follow,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _empty() => [
    const SizedBox(height: 40),
    Center(
      child: Container(
        width: 96,
        height: 96,
        decoration: const BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
        child: const Icon(Icons.confirmation_number_outlined, size: 40, color: AppColors.primary),
      ),
    ),
    const SizedBox(height: 22),
    Text('No repairs yet', textAlign: TextAlign.center, style: AppText.title.copyWith(fontSize: 26)),
    const SizedBox(height: 8),
    Text(
      'Enter the code on your ticket to follow your repair.',
      textAlign: TextAlign.center,
      style: AppText.paragraph.copyWith(fontSize: 17),
    ),
    const SizedBox(height: 22),
    Center(
      child: PillButton(
        key: const Key('empty_follow'),
        label: 'Follow a repair',
        icon: Icons.add_rounded,
        background: AppColors.primary,
        height: 52,
        fontSize: 17,
        onPressed: _follow,
      ),
    ),
  ];
}
