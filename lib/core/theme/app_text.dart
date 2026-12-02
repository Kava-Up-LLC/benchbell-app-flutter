import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The type scale of DESIGN.md §3. Bricolage Grotesque everywhere, tabular figures for codes and times.
abstract final class AppText {
  static const family = 'Bricolage Grotesque';
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: family,
    fontSize: 33,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    height: 1.08,
    color: AppColors.ink,
  );

  /// The code on the ticket, two lines: `R7Q` / `4K2`.
  static const code = TextStyle(
    fontFamily: family,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: 3,
    height: 1.1,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  static const title = TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: AppColors.ink,
  );
  static const navTitle = TextStyle(
    fontFamily: family,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// Item names on cards.
  static const item = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.ink,
  );
  static const paragraph = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.muted,
  );
  static const small = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.muted,
    fontFeatures: _tabular,
  );

  /// The code on job cards: 13/700, 1 letter spacing.
  static const cardCode = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
    color: AppColors.muted,
    fontFeatures: _tabular,
  );
  static const chip = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  static const label = TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink);
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.surface,
  );
}
