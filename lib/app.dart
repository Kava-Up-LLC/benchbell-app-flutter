import 'package:flutter/material.dart';

import 'app_services.dart';
import 'core/appambit/analytics.dart';
import 'core/local_store.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/floating_tab_bar.dart';
import 'features/customer/views/my_repairs_view.dart';
import 'features/shop/views/jobs_view.dart';
import 'features/shop/views/new_job_view.dart';
import 'features/start/views/shop_setup_view.dart';
import 'features/start/views/start_view.dart';

/// Start if no mode yet; shop: Shop setup if no shop, else the Jobs shell; customer: My repairs.
class App extends StatefulWidget {
  const App({super.key, required this.services});

  final AppServices services;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Tapping a notification opens My repairs with that job on top (HU-07), also when the tap launched the app.
    widget.services.push.onOpened(_openFromPush);
  }

  void _openFromPush(Map<String, String> data) {
    final id = data['id'];
    if (data['open'] != 'job' || id == null || widget.services.store.mode != AppMode.customer) return;
    widget.services.analytics.track(Events.pushOpened, {'kind': data['kind'] ?? 'ready'});
    widget.services.focusedJob.value = id;
    // Back to My repairs from wherever the customer was (Follow, Scan).
    _navigator.currentState?.popUntil((r) => r.isFirst);
  }

  Widget _home() {
    final s = widget.services;
    return switch (s.store.mode) {
      AppMode.customer => MyRepairsView(services: s),
      AppMode.shop when s.store.shopId != null => ShopShell(services: s),
      AppMode.shop => ShopSetupView(
        services: s,
        onDone: () => _replaceHome(ShopShell(services: s)),
      ),
      null => StartView(
        services: s,
        onCustomer: () => _replaceHome(MyRepairsView(services: s)),
        onShopReady: () => _replaceHome(ShopShell(services: s)),
      ),
    };
  }

  /// The choice is made: the new home replaces everything (no way back to Start).
  void _replaceHome(Widget home) {
    _navigator.currentState?.pushAndRemoveUntil(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => home,
        transitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Benchbell',
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _home(),
    );
  }
}

/// The shop's home: Jobs under the floating tab bar; the `+` opens New job.
class ShopShell extends StatefulWidget {
  const ShopShell({super.key, required this.services});

  final AppServices services;

  @override
  State<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends State<ShopShell> {
  /// Bumped when New job / Ticket closes, so Jobs reads again right away (navigation state, not app data).
  final _revision = ValueNotifier(0);

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }

  Future<void> _newJob() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NewJobView(services: widget.services)));
    if (mounted) _revision.value++;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: ValueListenableBuilder(
              valueListenable: _revision,
              builder: (context, revision, _) =>
                  JobsView(key: ValueKey('jobs-$revision'), services: widget.services, onNewJob: _newJob),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: FloatingTabBar(onNewJob: _newJob)),
        ],
      ),
    );
  }
}
