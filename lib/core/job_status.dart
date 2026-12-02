import 'package:flutter/material.dart';

import 'theme/app_colors.dart';

/// Received → In progress → Ready → Picked up (spec §2 rule 5). Forward only, one step per tap.
enum JobStatus {
  received('received', 'Received'),
  inProgress('in_progress', 'In progress'),
  ready('ready', 'Ready'),
  pickedUp('picked_up', 'Picked up');

  const JobStatus(this.wire, this.label);

  /// The name the cloud uses.
  final String wire;
  final String label;

  static JobStatus fromWire(String? s) => values.firstWhere((v) => v.wire == s, orElse: () => received);

  /// The status one tap moves it to; null after Picked up.
  JobStatus? get next => index + 1 < values.length ? values[index + 1] : null;

  /// The button that moves it there: Start work · Mark ready · Picked up.
  String? get nextAction => switch (this) {
    received => 'Start work',
    inProgress => 'Mark ready',
    ready => 'Picked up',
    pickedUp => null,
  };

  bool isBefore(JobStatus other) => index < other.index;

  /// Chip colors (DESIGN.md §2 + §5): Ready is the only loud one.
  Color get chipBackground => switch (this) {
    received => AppColors.receivedTint,
    inProgress => AppColors.progressTint,
    ready => AppColors.primary,
    pickedUp => AppColors.pickedTint,
  };
  Color get chipText => switch (this) {
    received => AppColors.received,
    inProgress => AppColors.progress,
    ready => AppColors.surface,
    pickedUp => AppColors.picked,
  };
  Color get chipDot => switch (this) {
    received => AppColors.received.withValues(alpha: 0.6),
    inProgress => AppColors.progressDot,
    ready => AppColors.surface,
    pickedUp => AppColors.picked.withValues(alpha: 0.6),
  };
}
