import 'package:flutter/material.dart';

/// Single source of truth for top-level navigation sections, labels, icons,
/// and compile-time const UI copy across the MyPulse Flutter app.
enum AppSection {
  dashboard(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
    filterHint: 'Tap a sender group to filter in Dashboard',
    filterTooltip: 'Filter in Dashboard',
    drillDownHint: 'Tap an event tag to drill down in Dashboard',
    openActionLabel: 'Open Dashboard ->',
  ),
  activityAndBills(
    label: 'Activity & Bills',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    filterHint: 'Tap a sender group to filter in Activity & Bills',
    filterTooltip: 'Filter in Activity & Bills',
    drillDownHint: 'Tap an event tag to drill down in Activity & Bills',
    openActionLabel: 'Open Activity & Bills ->',
  ),
  tenants(
    label: 'Tenants',
    icon: Icons.people_outline,
    selectedIcon: Icons.people,
    filterHint: 'Tap a sender group to filter in Tenants',
    filterTooltip: 'Filter in Tenants',
    drillDownHint: 'Tap an event tag to drill down in Tenants',
    openActionLabel: 'Open Tenants ->',
  ),
  exportAndData(
    label: 'Export & Data',
    icon: Icons.shield_outlined,
    selectedIcon: Icons.shield,
    filterHint: 'Tap a sender group to filter in Export & Data',
    filterTooltip: 'Filter in Export & Data',
    drillDownHint: 'Tap an event tag to drill down in Export & Data',
    openActionLabel: 'Open Export & Data ->',
  );

  const AppSection({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.filterHint,
    required this.filterTooltip,
    required this.drillDownHint,
    required this.openActionLabel,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String filterHint;
  final String filterTooltip;
  final String drillDownHint;
  final String openActionLabel;

  /// Bounds-safe lookup by tab index so out-of-range indices never throw
  /// a [RangeError].
  static AppSection fromIndex(int index) {
    if (index < 0 || index >= values.length) {
      return AppSection.dashboard;
    }
    return values[index];
  }
}
