import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/tenant_history_entry.dart';
import '../models/tenant_profile.dart';
import 'add_tenant_sheet.dart';
import 'tenant_rent_reminder_sheet.dart';

class TenantManagementView extends StatefulWidget {
  const TenantManagementView({
    super.key,
    required this.tenants,
    required this.onAddTenant,
    required this.onMarkPaid,
    required this.onDeleteTenant,
    required this.onArchiveTenant,
    required this.onLogReminder,
  });

  final List<TenantProfile> tenants;
  final ValueChanged<TenantProfile> onAddTenant;
  final ValueChanged<TenantProfile> onMarkPaid;
  final ValueChanged<TenantProfile> onDeleteTenant;
  final ValueChanged<TenantProfile> onArchiveTenant;
  final void Function(TenantProfile tenant, TenantHistoryEntry entry) onLogReminder;

  @override
  State<TenantManagementView> createState() => _TenantManagementViewState();
}

class _TenantManagementViewState extends State<TenantManagementView> {
  bool _showPrevious = false;

  Color _statusBg(TenantPaymentStatus status) {
    switch (status) {
      case TenantPaymentStatus.paid:
        return const Color(0xFFDCFCE7);
      case TenantPaymentStatus.dueSoon:
        return const Color(0xFFFEF3C7);
      case TenantPaymentStatus.overdue:
        return const Color(0xFFFEE2E2);
    }
  }

  Color _statusFg(TenantPaymentStatus status) {
    switch (status) {
      case TenantPaymentStatus.paid:
        return const Color(0xFF166534);
      case TenantPaymentStatus.dueSoon:
        return const Color(0xFF92400E);
      case TenantPaymentStatus.overdue:
        return const Color(0xFF991B1B);
    }
  }

  void _showHistorySheet(BuildContext context, TenantProfile tenant) {
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final fmt = DateFormat('d MMM yyyy');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${tenant.fullName} — Tenure History',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                tenant.isActive
                    ? 'Active lease · ${tenant.unitLabel}'
                    : 'Moved out ${tenant.movedOutDate != null ? fmt.format(tenant.movedOutDate!) : ''} · ${tenant.unitLabel}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (tenant.history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('No payments or reminders logged yet.', textAlign: TextAlign.center),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: tenant.history.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final h = tenant.history[i];
                      final isPayment = h.type == 'payment';
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          isPayment ? Icons.payments_outlined : Icons.send_outlined,
                          color: isPayment ? Colors.green : Colors.blueGrey,
                        ),
                        title: Text(h.title),
                        subtitle: Text('${fmt.format(h.date)} · ${h.channel}'),
                        trailing: Text(
                          inr.format(h.amount),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final activeTenants = widget.tenants.where((t) => t.isActive).toList();
    final previousTenants = widget.tenants.where((t) => !t.isActive).toList();
    final visible = _showPrevious ? previousTenants : activeTenants;

    final totalExpected = activeTenants.fold<double>(0.0, (s, t) => s + t.monthlyRent);
    final totalCollected = activeTenants
        .where((t) => t.status == TenantPaymentStatus.paid)
        .fold<double>(0.0, (s, t) => s + t.monthlyRent);
    final totalDeposit = activeTenants.fold<double>(0.0, (s, t) => s + t.securityDeposit);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tenant Hub',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${activeTenants.length} active · ${previousTenants.length} previous',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () async {
                final created = await showAddTenantSheet(context);
                if (created != null) widget.onAddTenant(created);
              },
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Add Tenant'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text('Active (${activeTenants.length})')),
            ButtonSegment(value: true, label: Text('Previous (${previousTenants.length})')),
          ],
          selected: {_showPrevious},
          onSelectionChanged: (s) => setState(() => _showPrevious = s.first),
        ),
        const SizedBox(height: 12),
        if (!_showPrevious) ...[
          Row(
            children: [
              _KpiCard(label: 'Monthly Rent', value: inr.format(totalExpected)),
              const SizedBox(width: 8),
              _KpiCard(label: 'Collected', value: inr.format(totalCollected)),
              const SizedBox(width: 8),
              _KpiCard(label: 'Deposits Held', value: inr.format(totalDeposit)),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (visible.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _showPrevious
                    ? 'No previous tenants archived yet.'
                    : 'No active tenants. Tap Add Tenant to get started.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...visible.map((t) {
            final leaseEndStr = DateFormat('MMM yyyy').format(t.leaseEnd);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            t.fullName.isNotEmpty ? t.fullName[0].toUpperCase() : 'T',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.fullName,
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                t.isActive
                                    ? '${t.unitLabel} · Due day ${t.rentDueDay} · Till $leaseEndStr'
                                    : '${t.unitLabel} · Archived tenant (${t.history.length} records)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                '${t.formattedPhone} · ${t.email}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (t.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _statusBg(t.status),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              t.status.label,
                              style: TextStyle(
                                color: _statusFg(t.status),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (t.isActive) ...[
                          OutlinedButton.icon(
                            onPressed: () => showTenantRentReminderSheet(
                              context,
                              tenant: t,
                              onReminderSent: (entry) => widget.onLogReminder(t, entry),
                            ),
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Send Reminder'),
                          ),
                          if (t.status != TenantPaymentStatus.paid)
                            TextButton.icon(
                              onPressed: () => widget.onMarkPaid(t),
                              icon: const Icon(Icons.check_circle_outline, size: 16),
                              label: const Text('Mark Paid'),
                            ),
                          TextButton.icon(
                            onPressed: () => widget.onArchiveTenant(t),
                            icon: const Icon(Icons.archive_outlined, size: 16),
                            label: const Text('Move Out'),
                          ),
                        ],
                        TextButton.icon(
                          onPressed: () => _showHistorySheet(context, t),
                          icon: const Icon(Icons.history_rounded, size: 16),
                          label: Text('History (${t.history.length})'),
                        ),
                        IconButton(
                          tooltip: 'Remove tenant',
                          onPressed: () => widget.onDeleteTenant(t),
                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 1),
          ],
        ),
      ),
    );
  }
}
