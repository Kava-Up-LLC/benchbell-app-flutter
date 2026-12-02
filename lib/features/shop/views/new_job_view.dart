import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/headers.dart';
import '../../../core/widgets/labeled_field.dart';
import '../job_draft.dart';
import '../new_job_controller.dart';
import 'ticket_view.dart';

/// New job (F2, HU-03, design/screens/04): Customer name · Item · Problem · the Mark-ready hint · Create ticket.
class NewJobView extends StatefulWidget {
  const NewJobView({super.key, required this.services});

  final AppServices services;

  @override
  State<NewJobView> createState() => _NewJobViewState();
}

class _NewJobViewState extends State<NewJobView> {
  late final _controller = NewJobController(jobs: widget.services.jobs, analytics: widget.services.analytics);
  final _name = TextEditingController();
  final _item = TextEditingController();
  final _problem = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    _item.dispose();
    _problem.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final job = await _controller.submit();
    if (job == null || !mounted) return;
    // The ticket replaces the form: Back or Done from it go straight to Jobs.
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => TicketView(services: widget.services, job: job, shopName: widget.services.store.shopName ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final d = _controller.draft;
            return Column(
              children: [
                const NavHeader(title: 'New job'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      if (_controller.failure != null) ...[
                        AlertBanner(failure: _controller.failure!, onRetry: _submit),
                        const SizedBox(height: 16),
                      ],
                      LabeledField(
                        fieldKey: const Key('customer_name'),
                        label: 'Customer name',
                        controller: _name,
                        icon: Icons.person_outline_rounded,
                        hint: 'Maria',
                        maxLength: JobDraft.maxName,
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        onChanged: (v) => _controller.update(customerName: v),
                      ),
                      const SizedBox(height: 18),
                      LabeledField(
                        fieldKey: const Key('item'),
                        label: 'Item',
                        controller: _item,
                        icon: Icons.build_outlined,
                        hint: 'iPhone 13',
                        maxLength: JobDraft.maxItem,
                        textInputAction: TextInputAction.next,
                        onChanged: (v) => _controller.update(item: v),
                      ),
                      const SizedBox(height: 18),
                      LabeledField(
                        fieldKey: const Key('problem'),
                        label: 'Problem',
                        controller: _problem,
                        hint: 'Broken screen, touch works',
                        maxLength: JobDraft.maxProblem,
                        capitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        onChanged: (v) => _controller.update(problem: v),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 18),
                      HintBox(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: 'When you tap '),
                              const TextSpan(
                                text: 'Mark ready',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(text: ', ${d.customerOrDefault} gets “${d.readyPreview}”.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                BottomAction(
                  child: PrimaryButton(
                    key: const Key('create_ticket'),
                    label: 'Create ticket',
                    icon: Icons.confirmation_number_outlined,
                    busy: _controller.busy,
                    onPressed: _controller.canSubmit ? _submit : null,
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
