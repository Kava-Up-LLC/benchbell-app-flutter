import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../job_code.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The claim ticket (DESIGN.md §5, design/screens/05): shop, "iPhone 13 · Maria", problem, the perforation,
/// QR 132 + "Code" + the code on two lines, and the help line.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.shopName, required this.title, required this.problem, required this.code});

  final String shopName;

  /// "iPhone 13 · Maria".
  final String title;
  final String problem;

  /// "R7Q4K2".
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shopName, style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(title, style: AppText.title.copyWith(fontSize: 22)),
                const SizedBox(height: 4),
                Text(problem, style: AppText.paragraph.copyWith(fontSize: 16, height: 1.3)),
              ],
            ),
          ),
          const Perforation(),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
            child: Row(
              children: [
                QrImageView(
                  key: const Key('ticket_qr'),
                  data: JobCode.qrPayload(code),
                  size: 132,
                  padding: EdgeInsets.zero,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Code', style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          code.length == JobCode.length ? '${code.substring(0, 3)}\n${code.substring(3)}' : code,
                          key: const Key('ticket_code'),
                          style: AppText.code,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
            child: Text(
              'Scan the QR or enter the code in Benchbell to follow this repair.',
              style: AppText.paragraph.copyWith(fontSize: 15, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2 px dashed `line` with a 24 px half-circle notch in `bg` at each end (DESIGN.md §4).
class Perforation extends StatelessWidget {
  const Perforation({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: CustomPaint(size: Size(double.infinity, 2), painter: _DashPainter()),
          ),
          Positioned(left: -12, child: _notch()),
          Positioned(right: -12, child: _notch()),
        ],
      ),
    );
  }

  Widget _notch() => Container(
    width: 24,
    height: 24,
    decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 2;
    const dash = 8.0;
    const gap = 6.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + dash).clamp(0, size.width), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
