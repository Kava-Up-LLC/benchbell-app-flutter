import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/appambit/analytics.dart';
import '../../../core/job_status.dart';
import '../../../core/local_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/ticket_card.dart';
import 'shop_setup_view.dart';

/// First open (F1, HU-01, design/screens/01): "It's ready. No call needed." · I'm a shop · I'm a customer.
class StartView extends StatelessWidget {
  const StartView({super.key, required this.services, required this.onCustomer, required this.onShopReady});

  final AppServices services;

  /// The customer choice is final right away: the app opens My repairs from now on.
  final VoidCallback onCustomer;

  /// The shop choice is final once the shop has a name (Shop setup).
  final VoidCallback onShopReady;

  Future<void> _customer() async {
    await services.store.saveMode(AppMode.customer);
    services.analytics.track(Events.modeChosen, {'mode': 'customer'});
    onCustomer();
  }

  void _shop(BuildContext context) {
    services.analytics.track(Events.modeChosen, {'mode': 'shop'});
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShopSetupView(services: services, onDone: onShopReady),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      const Center(child: _TicketArt()),
                      const Spacer(),
                      const SizedBox(height: 28),
                      const Text("It's ready.\nNo call needed.", style: AppText.display),
                      const SizedBox(height: 14),
                      Text(
                        'Shops track each repair. Customers follow theirs with the code on the ticket and get a ping '
                        "when it's ready.",
                        style: AppText.paragraph.copyWith(fontSize: 17),
                      ),
                      const Spacer(),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        key: const Key('start_shop'),
                        label: "I'm a shop",
                        icon: Icons.storefront_rounded,
                        onPressed: () => _shop(context),
                      ),
                      const SizedBox(height: 12),
                      OutlineButtonWide(
                        key: const Key('start_customer'),
                        label: "I'm a customer",
                        icon: Icons.confirmation_number_outlined,
                        onPressed: _customer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tilted ticket with the Ready chip and the bell badge (design/screens/01). Sample data, decoration only.
class _TicketArt extends StatelessWidget {
  const _TicketArt();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 300,
        height: 270,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: 30,
              child: Transform.rotate(
                angle: -5 * math.pi / 180,
                child: Container(
                  width: 280,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: AppColors.shadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TICKET R7Q 4K2', style: AppText.cardCode.copyWith(fontSize: 12)),
                            const SizedBox(height: 6),
                            Text('iPhone 13', style: AppText.title.copyWith(fontSize: 22)),
                            const SizedBox(height: 2),
                            Text('Broken screen · Maria', style: AppText.paragraph.copyWith(fontSize: 15, height: 1.3)),
                            const SizedBox(height: 14),
                            const StatusChip(status: JobStatus.ready),
                          ],
                        ),
                      ),
                      const Perforation(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 10, 22, 26),
                        child: Text('Fix-It Corner', style: AppText.small.copyWith(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.readyShadow,
                ),
                child: const Icon(Icons.notifications_none_rounded, size: 36, color: AppColors.surface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
