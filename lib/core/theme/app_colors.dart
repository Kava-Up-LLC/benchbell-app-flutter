import 'package:flutter/material.dart';

/// The color tokens of DESIGN.md §2. Views never hard-code a color: they read it from here.
abstract final class AppColors {
  static const bg = Color(0xFFF2F1F5);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1C1720);
  static const muted = Color(0xFF5E5866);
  static const line = Color(0xFFE0DDE6);
  static const primary = Color(0xFFC2185B);
  static const primaryDeep = Color(0xFF9E1249);
  static const primaryTint = Color(0xFFFBE4EE);
  static const plum = Color(0xFF3A1530);
  static const received = Color(0xFF5F6675);
  static const receivedTint = Color(0xFFECEDF1);
  static const progress = Color(0xFF8A5A00);
  static const progressTint = Color(0xFFFCF0D6);
  static const progressDot = Color(0xFFE3A32B);
  static const picked = Color(0xFF6F6A78);
  static const pickedTint = Color(0xFFEFEDF2);

  /// The outline of a stepper dot not reached yet (DESIGN.md §5).
  static const future = Color(0xFFC9C4D0);

  /// Skeleton blocks while a screen loads or has no connection (design/screens/14).
  static const skeleton = Color(0xFFE2E0E6);

  /// The scan screen's dark background (design/screens/10).
  static const scanBg = Color(0xFF2B2731);

  /// The one shadow for cards and floating things: 0 6 20 rgba(28,23,32,0.07).
  static const shadow = <BoxShadow>[BoxShadow(color: Color(0x121C1720), offset: Offset(0, 6), blurRadius: 20)];

  /// The Ready card's shadow: 0 12 28 rgba(194,24,91,.25).
  static const readyShadow = <BoxShadow>[BoxShadow(color: Color(0x40C2185B), offset: Offset(0, 12), blurRadius: 28)];
}
