import 'package:flutter/material.dart';

class PulseSummaryMetric {
  const PulseSummaryMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

class PulseSummaryData {
  const PulseSummaryData({
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.primaryValue,
    this.metrics = const [],
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String subtitle;
  final String primaryLabel;
  final double primaryValue;
  final List<PulseSummaryMetric> metrics;
  final String? actionLabel;
  final VoidCallback? onActionTap;
}
