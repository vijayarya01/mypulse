import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/mypulse_models.dart';

class TenantRentCard extends StatelessWidget {
  final TenantRentItem tenant;
  final NumberFormat inrFormat;
  final VoidCallback onPreviewAndSend;
  final VoidCallback onMarkReceived;
  final VoidCallback onEdit;
  final VoidCallback onViewHistory;
  final VoidCallback onManageAgreement;

  const TenantRentCard({
    super.key,
    required this.tenant,
    required this.inrFormat,
    required this.onPreviewAndSend,
    required this.onMarkReceived,
    required this.onEdit,
    required this.onViewHistory,
    required this.onManageAgreement,
  });

  @override
  Widget build(BuildContext context) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isOverdue =
        !tenant.received && tenant.dueDate.compareTo(todayStr) < 0;
    final hasAgreement = (tenant.agreementPath ?? '').isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tenant.name} • ${tenant.floor}',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Due: ${tenant.dueDate} • +91 ${tenant.phone}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isOverdue ? Colors.red.shade600 : Colors.grey,
                          fontWeight:
                              isOverdue ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      inrFormat.format(tenant.totalDue),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: (tenant.received
                                ? Colors.green
                                : isOverdue
                                    ? Colors.red
                                    : Colors.amber)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tenant.received
                            ? 'Received ✓'
                            : isOverdue
                                ? 'Overdue'
                                : 'Due Soon',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tenant.received
                              ? Colors.green.shade700
                              : isOverdue
                                  ? Colors.red.shade700
                                  : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  onTap: onManageAgreement,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (hasAgreement ? Colors.teal : Colors.grey)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasAgreement
                              ? Icons.description_outlined
                              : Icons.upload_file_outlined,
                          size: 14,
                          color: hasAgreement ? Colors.teal : Colors.grey.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hasAgreement ? 'Agreement ✓' : 'Attach Agreement',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color:
                                hasAgreement ? Colors.teal : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: onViewHistory,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history,
                            size: 14, color: Color(0xFF4F46E5)),
                        const SizedBox(width: 4),
                        Text(
                          'History (${tenant.history.length})',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit Tenant',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('Rent: ${inrFormat.format(tenant.rent)}',
                      style: const TextStyle(fontSize: 11)),
                ),
                if (tenant.electricity > 0)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text('Elec: ${inrFormat.format(tenant.electricity)}',
                        style: const TextStyle(fontSize: 11)),
                  ),
                if (tenant.maintenance > 0)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text(
                        'Maint: ${inrFormat.format(tenant.maintenance)}',
                        style: const TextStyle(fontSize: 11)),
                  ),
                if (tenant.other > 0)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text('Other: ${inrFormat.format(tenant.other)}',
                        style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            if (tenant.lastReminded != null) ...[
              const SizedBox(height: 6),
              Text(
                'Last reminded on ${tenant.lastReminded}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
            if (!tenant.received) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                      ),
                      onPressed: onPreviewAndSend,
                      icon: const Icon(Icons.send, size: 16),
                      label: const Text('Preview & Send'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onMarkReceived,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Received'),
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
