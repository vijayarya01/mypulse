import 'package:flutter/material.dart';
import '../models/pulse_analytics_models.dart';

class PulseDrillDownCallbacks {
  const PulseDrillDownCallbacks({
    required this.onOpenLedgerDebits,
    required this.onOpenLedgerCredits,
    required this.onOpenCategory,
    required this.onOpenEventTag,
    required this.onOpenBillsReminders,
    required this.onOpenTenantRent,
  });

  final VoidCallback onOpenLedgerDebits;
  final VoidCallback onOpenLedgerCredits;
  final ValueChanged<String> onOpenCategory;
  final ValueChanged<String> onOpenEventTag;
  final VoidCallback onOpenBillsReminders;
  final VoidCallback onOpenTenantRent;
}

void dispatchPulseDrillDown(
  PulseDrillDownTarget? target,
  PulseDrillDownCallbacks callbacks,
) {
  if (target == null) return;
  switch (target.module) {
    case PulseDrillDownModule.ledgerDebits:
      callbacks.onOpenLedgerDebits();
    case PulseDrillDownModule.ledgerCredits:
      callbacks.onOpenLedgerCredits();
    case PulseDrillDownModule.categoryTag:
      callbacks.onOpenCategory(target.filterKey ?? '');
    case PulseDrillDownModule.eventTag:
      callbacks.onOpenEventTag(target.filterKey ?? '');
    case PulseDrillDownModule.billsReminders:
      callbacks.onOpenBillsReminders();
    case PulseDrillDownModule.tenantRent:
      callbacks.onOpenTenantRent();
  }
}
