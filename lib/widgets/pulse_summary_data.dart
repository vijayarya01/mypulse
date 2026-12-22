import 'package:flutter/material.dart';

enum PulseStatusTone { urgent, action, calm }

class PulseSummaryData {
  const PulseSummaryData({
    required this.periodLabel,
    required this.formattedAmount,
    required this.contextSubtitle,
    required this.statusBadgeText,
    required this.statusTone,
    this.actionLabel,
    this.onActionTap,
  });

  final String periodLabel;
  final String formattedAmount;
  final String contextSubtitle;
  final String statusBadgeText;
  final PulseStatusTone statusTone;
  final String? actionLabel;
  final VoidCallback? onActionTap;
}
