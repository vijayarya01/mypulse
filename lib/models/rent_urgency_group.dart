import 'package:flutter/foundation.dart';

enum RentUrgencyBucket {
  overdue,
  dueSoon,
  upcoming,
  paid,
}

@immutable
class RentReminderSummary {
  const RentReminderSummary({
    required this.id,
    required this.tenantLabel,
    required this.dueDateLabel,
    required this.amount,
    required this.daysUntilDue,
    required this.isPaid,
  });

  final String id;
  final String tenantLabel;
  final String dueDateLabel;
  final double amount;
  final int daysUntilDue;
  final bool isPaid;

  RentUrgencyBucket get bucket {
    if (isPaid) return RentUrgencyBucket.paid;
    if (daysUntilDue < 0) return RentUrgencyBucket.overdue;
    if (daysUntilDue <= 7) return RentUrgencyBucket.dueSoon;
    return RentUrgencyBucket.upcoming;
  }
}

class RentUrgencySections {
  const RentUrgencySections({
    required this.urgentItems,
    required this.upcomingItems,
    required this.paidItems,
  });

  final List<RentReminderSummary> urgentItems;
  final List<RentReminderSummary> upcomingItems;
  final List<RentReminderSummary> paidItems;

  factory RentUrgencySections.fromItems(List<RentReminderSummary> items) {
    final urgent = <RentReminderSummary>[];
    final upcoming = <RentReminderSummary>[];
    final paid = <RentReminderSummary>[];

    for (final item in items) {
      switch (item.bucket) {
        case RentUrgencyBucket.overdue:
        case RentUrgencyBucket.dueSoon:
          urgent.add(item);
        case RentUrgencyBucket.upcoming:
          upcoming.add(item);
        case RentUrgencyBucket.paid:
          paid.add(item);
      }
    }

    urgent.sort((a, b) => a.daysUntilDue.compareTo(b.daysUntilDue));
    upcoming.sort((a, b) => a.daysUntilDue.compareTo(b.daysUntilDue));
    paid.sort((a, b) => a.tenantLabel.compareTo(b.tenantLabel));

    return RentUrgencySections(
      urgentItems: urgent,
      upcomingItems: upcoming,
      paidItems: paid,
    );
  }
}
