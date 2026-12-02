import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/labeled_field.dart';
import '../shop_setup_controller.dart';

/// "Your shop" (HU-02, design/screens/02): What's your shop called? · Shop name · Start taking jobs.
class ShopSetupView extends StatefulWidget {
  const ShopSetupView({super.key, required this.services, required this.onDone});

  final AppServices services;
  final VoidCallback onDone;

  @override
  State<ShopSetupView> createState() => _ShopSetupViewState();
}

class _ShopSetupViewState extends State<ShopSetupView> {
  late final _controller = ShopSetupController(widget.services);
  final _name = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (await _controller.submit()) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            children: [
              const NavHeader(title: 'Your shop'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [
                    if (_controller.failure != null) ...[
                      AlertBanner(failure: _controller.failure!, onRetry: _submit),
                      const SizedBox(height: 16),
                    ],
                    const Text("What's your shop called?", style: AppText.title),
                    const SizedBox(height: 8),
                    Text(
                      'Customers see it when they follow their repair.',
                      style: AppText.paragraph.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 22),
                    LabeledField(
                      fieldKey: const Key('shop_name'),
                      label: 'Shop name',
                      controller: _name,
                      icon: Icons.storefront_rounded,
                      hint: 'Fix-It Corner',
                      maxLength: ShopSetupController.maxName,
                      autofocus: true,
                      onChanged: _controller.setName,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                ),
              ),
              BottomAction(
                child: PrimaryButton(
                  key: const Key('start_taking_jobs'),
                  label: 'Start taking jobs',
                  busy: _controller.busy,
                  onPressed: _controller.canSubmit ? _submit : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
