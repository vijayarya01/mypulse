import 'package:flutter/material.dart';
import '../models/rent_urgency_group.dart';
import 'calm_item_row.dart';

class UrgencyRentRemindersList extends StatefulWidget {
  const UrgencyRentRemindersList({
    super.key,
    required this.items,
    required this.formatCurrency,
    this.onItemTap,
  });

  final List<RentReminderSummary> items;
  final String Function(double amount) formatCurrency;
  final ValueChanged<RentReminderSummary>? onItemTap;

  @override
  State<UrgencyRentRemindersList> createState() =>
      _UrgencyRentRemindersListState();
}

class _UrgencyRentRemindersListState extends State<UrgencyRentRemindersList> {
  bool _paidExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = RentUrgencySections.fromItems(widget.items);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sections.urgentItems.isNotEmpty) ...[
          _SectionHeading(
            title: 'Overdue & due soon',
            count: sections.urgentItems.length,
            badgeColor: theme.colorScheme.errorContainer,
            badgeTextColor: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(height: 8),
          ...sections.urgentItems.map((item) => _buildRow(context, item)),
          const SizedBox(height: 16),
        ],
        if (sections.upcomingItems.isNotEmpty) ...[
          _SectionHeading(
            title: 'Upcoming this cycle',
            count: sections.upcomingItems.length,
            badgeColor: theme.colorScheme.secondaryContainer,
            badgeTextColor: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(height: 8),
          ...sections.upcomingItems.map((item) => _buildRow(context, item)),
          const SizedBox(height: 16),
        ],
        if (sections.paidItems.isNotEmpty) ...[
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _paidExpanded = !_paidExpanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SectionHeading(
                      title: 'Paid this cycle',
                      count: sections.paidItems.length,
                      badgeColor: theme.colorScheme.surfaceContainerHighest,
                      badgeTextColor: theme.colorScheme.onSurfaceVariant,
                    ),
                    Icon(
                      _paidExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_paidExpanded) ...[
            const SizedBox(height: 8),
            ...sections.paidItems.map((item) => _buildRow(context, item)),
          ],
        ],
      ],
    );
  }

  Widget _buildRow(BuildContext context, RentReminderSummary item) {
    final theme = Theme.of(context);
    final statusLabel = switch (item.bucket) {
      RentUrgencyBucket.overdue => 'Overdue',
      RentUrgencyBucket.dueSoon => 'Due soon',
      RentUrgencyBucket.upcoming => 'Scheduled',
      RentUrgencyBucket.paid => 'Paid',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: CalmItemRow(
          title: item.tenantLabel,
          subtitle: item.dueDateLabel,
          formattedAmount: widget.formatCurrency(item.amount),
          trailingBadge: Text(
            statusLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: item.bucket == RentUrgencyBucket.overdue
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          onTap: () => widget.onItemTap?.call(item),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.count,
    required this.badgeColor,
    required this.badgeTextColor,
  });

  final String title;
  final int count;
  final Color badgeColor;
  final Color badgeTextColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: theme.textTheme.labelSmall?.copyWith(
              color: badgeTextColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
