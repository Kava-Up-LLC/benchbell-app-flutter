import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/status_chip.dart';
import '../follow_controller.dart';
import 'scan_view.dart';

/// Follow a repair (HU-05/06, design/screens/09): the 6 code boxes, "Found your repair", **Scan the QR**,
/// **Follow this repair**. Pops with the followed job.
class FollowView extends StatefulWidget {
  const FollowView({super.key, required this.services});

  final AppServices services;

  @override
  State<FollowView> createState() => _FollowViewState();
}

class _FollowViewState extends State<FollowView> {
  late final _controller = FollowController(follows: widget.services.follows, analytics: widget.services.analytics);
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    _focus.unfocus();
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const ScanView()));
    if (code == null || !mounted) return;
    _code.text = code;
    await _controller.setCode(code, via: 'qr');
  }

  Future<void> _follow() async {
    final job = await _controller.follow();
    if (job != null && mounted) Navigator.of(context).pop(job);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final c = _controller;
            return Column(
              children: [
                const NavHeader(title: 'Follow a repair'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      if (c.failure != null) ...[
                        AlertBanner(failure: c.failure!, onRetry: c.found == null ? c.peek : _follow),
                        const SizedBox(height: 16),
                      ],
                      Text('Enter the code on your ticket', style: AppText.title.copyWith(fontSize: 26)),
                      const SizedBox(height: 22),
                      CodeBoxes(controller: _code, focusNode: _focus, onChanged: (v) => _controller.setCode(v)),
                      const SizedBox(height: 20),
                      if (c.peeking)
                        const Center(
                          child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                          ),
                        )
                      else if (c.found != null)
                        SurfaceCard(
                          key: const Key('found_card'),
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          child: Row(
                            children: [
                              const IconBadge(),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${c.found!.item} · ${c.found!.shopName}',
                                      style: AppText.item.copyWith(fontSize: 17),
                                    ),
                                    Text('Found your repair', style: AppText.small.copyWith(fontSize: 15)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusChip(status: c.found!.status),
                            ],
                          ),
                        )
                      else if (c.notFound)
                        Text(
                          'No repair with that code.',
                          key: const Key('not_found'),
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(color: AppColors.primaryDeep),
                        ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          const Expanded(child: Divider(color: AppColors.line, thickness: 1.5)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text('or', style: AppText.paragraph.copyWith(fontSize: 16)),
                          ),
                          const Expanded(child: Divider(color: AppColors.line, thickness: 1.5)),
                        ],
                      ),
                      const SizedBox(height: 22),
                      OutlineButtonWide(
                        key: const Key('scan_qr'),
                        label: 'Scan the QR',
                        icon: Icons.qr_code_scanner_rounded,
                        onPressed: _scan,
                      ),
                    ],
                  ),
                ),
                BottomAction(
                  child: PrimaryButton(
                    key: const Key('follow_this'),
                    label: 'Follow this repair',
                    busy: c.busy,
                    onPressed: c.canFollow ? _follow : null,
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
