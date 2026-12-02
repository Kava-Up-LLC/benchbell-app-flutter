import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/job_code.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/ticket_card.dart';
import '../data/job.dart';

/// The ticket right after Create ticket (HU-03, design/screens/05): the card with QR and code, Share / Done.
class TicketView extends StatelessWidget {
  const TicketView({super.key, required this.services, required this.job, required this.shopName});

  final AppServices services;
  final Job job;
  final String shopName;

  /// The code and one line — no customer name (anyone with the code can see the job).
  String get shareText =>
      'Follow your ${job.item} repair at $shopName in Benchbell. Your code: ${JobCode.format(job.code)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const NavHeader(title: 'Ticket'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(26, 16, 26, 20),
                children: [
                  TicketCard(
                    shopName: shopName,
                    title: '${job.item} · ${job.customerName}',
                    problem: job.problem,
                    code: job.code,
                  ),
                ],
              ),
            ),
            BottomAction(
              child: Row(
                children: [
                  Expanded(
                    child: OutlineButtonWide(
                      key: const Key('ticket_share'),
                      label: 'Share',
                      icon: Icons.ios_share_rounded,
                      onPressed: () => services.share(shareText),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('ticket_done'),
                      label: 'Done',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
