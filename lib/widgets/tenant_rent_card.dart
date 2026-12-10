import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mypulse_models.dart';

class TenantRentCard extends StatelessWidget {
  final TenantRentItem tenant;
  final NumberFormat inrFormat;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onNoLongerTenant;
  final VoidCallback onPreviewAndSend;
  final VoidCallback onMarkReceived;
  final VoidCallback onViewHistory;
  final VoidCallback onManageAgreement;

  const TenantRentCard({
    super.key,
    required this.tenant,
    required this.inrFormat,
    required this.onEdit,
    this.onDelete,
    this.onNoLongerTenant,
    required this.onPreviewAndSend,
    required this.onMarkReceived,
    required this.onViewHistory,
    required this.onManageAgreement,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isOverdue = !tenant.received &&
        tenant.dueDate.isNotEmpty &&
        tenant.dueDate.compareTo(todayStr) < 0;
    final hasAgreement = (tenant.agreementPath ?? '').trim().isNotEmpty;
    final noteText = (tenant.reminderNote ?? '').trim();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isOverdue
              ? colorScheme.error.withValues(alpha: 0.5)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tenant.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tenant.floor} • Due: ${tenant.dueDate}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (tenant.phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '+91 ${tenant.phone}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Tenant',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEdit,
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Delete Tenant',
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: colorScheme.error,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Chip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(
                    tenant.received
                        ? 'Received ✓'
                        : (isOverdue ? 'Overdue' : 'Due Soon'),
                  ),
                ),
                Chip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('Total: ${inrFormat.format(tenant.totalDue)}'),
                ),
                Chip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('Rent: ${inrFormat.format(tenant.rent)}'),
                ),
                if (tenant.electricity > 0)
                  Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text('Elec: ${inrFormat.format(tenant.electricity)}'),
                  ),
                if (tenant.maintenance > 0)
                  Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text('Maint: ${inrFormat.format(tenant.maintenance)}'),
                  ),
                if (tenant.other > 0)
                  Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text('Other: ${inrFormat.format(tenant.other)}'),
                  ),
              ],
            ),
            if (noteText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Note: $noteText',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (tenant.lastReminded != null && tenant.lastReminded!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Last reminded: ${tenant.lastReminded}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.history, size: 16),
                  label: Text('History (${tenant.history.length})'),
                  onPressed: onViewHistory,
                ),
                ActionChip(
                  avatar: Icon(
                    hasAgreement ? Icons.description : Icons.attach_file,
                    size: 16,
                  ),
                  label: Text(hasAgreement ? 'Agreement' : 'Attach Lease'),
                  onPressed: onManageAgreement,
                ),
                if (onNoLongerTenant != null)
                  ActionChip(
                    avatar: const Icon(Icons.person_off_outlined, size: 16),
                    label: const Text('No Longer Tenant'),
                    onPressed: onNoLongerTenant,
                  ),
              ],
            ),
            if (!tenant.received) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPreviewAndSend,
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: const Text('Preview & Send'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onMarkReceived,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Received'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
