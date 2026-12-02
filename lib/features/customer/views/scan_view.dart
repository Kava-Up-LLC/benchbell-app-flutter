import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/job_code.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/headers.dart';

/// Scan the QR (HU-06, design/screens/10): the camera with a frame, "Point the camera at the QR on your
/// ticket.", **Type the code instead**. Pops with the code inside a Benchbell QR (`benchbell:R7Q4K2`).
class ScanView extends StatefulWidget {
  const ScanView({super.key});

  @override
  State<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<ScanView> {
  final _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  /// The line under the frame: the help text, or "That QR isn't a Benchbell ticket." (screen state only).
  final _message = ValueNotifier<String?>(null);
  bool _done = false;

  @override
  void dispose() {
    _scanner.dispose();
    _message.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final code = JobCode.fromQr(b.rawValue);
      if (code != null) {
        _done = true;
        Navigator.of(context).pop(code);
        return;
      }
    }
    if (capture.barcodes.isNotEmpty) _message.value = "That QR isn't a Benchbell ticket.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scanBg,
      body: SafeArea(
        child: Column(
          children: [
            const NavHeader(title: 'Scan the QR', dark: true),
            const Spacer(),
            Center(
              child: Container(
                width: 290,
                height: 290,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.surface, width: 4),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: MobileScanner(
                    controller: _scanner,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) =>
                        _CameraProblem(denied: error.errorCode == MobileScannerErrorCode.permissionDenied),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ValueListenableBuilder(
                valueListenable: _message,
                builder: (context, message, _) => Text(
                  message ?? 'Point the camera at the QR on your ticket.',
                  key: const Key('scan_message'),
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.surface, fontSize: 17, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            const Spacer(),
            BottomAction(
              child: SizedBox(
                width: double.infinity,
                child: PillButton(
                  key: const Key('type_code_instead'),
                  label: 'Type the code instead',
                  background: AppColors.bg,
                  foreground: AppColors.ink,
                  height: 56,
                  fontSize: 17,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera denied or missing (spec §11 R6): how to allow it, and the button below to type the code.
class _CameraProblem extends StatelessWidget {
  const _CameraProblem({required this.denied});

  final bool denied;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.scanBg,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.no_photography_outlined, size: 36, color: AppColors.surface),
            const SizedBox(height: 12),
            Text(
              denied
                  ? 'Benchbell can’t use the camera. Allow the camera for Benchbell in your phone’s Settings.'
                  : 'The camera isn’t available on this phone.',
              key: const Key('camera_problem'),
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.surface, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
