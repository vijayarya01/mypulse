import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/mypulse_models.dart';

class TenantRentCard extends StatelessWidget {
  final TenantRentItem tenant;
  final NumberFormat inrFormat;
  final VoidCallback onPreviewAndSend;
  final VoidCallback onMarkReceived;
  final VoidCallback onEdit;
  final VoidCallback? onManageAgreement;
  final VoidCallback? onViewHistory;

  const TenantRentCard({
    super.key,
    required this.tenant,
    required this.inrFormat,
    required this.onPreviewAndSend,
    required this.onMarkReceived,
    required this.onEdit,
    this.onManageAgreement,
    this.onViewHistory,
  });

  @override
  Widget build(BuildContext context) {
    final hasAgreement =
        tenant.agreementPath != null && tenant.agreementPath!.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tenant.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: onEdit,
                  tooltip: 'Edit tenant',
                ),
              ],
            ),
            Text(
              'Floor: ${tenant.floor} • Phone: ${tenant.phone}',
              style: TextStyle(color: Colors.grey[700], fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rent: ${inrFormat.format(tenant.rent)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          'Elec: ${inrFormat.format(tenant.electricity)} | Maint: ${inrFormat.format(tenant.maintenance)} | Other: ${inrFormat.format(tenant.other)}',
                          style: TextStyle(color: Colors.grey[700], fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    inrFormat.format(tenant.totalDue),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.indigo,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tenant.lastReminded == null
                      ? 'No reminder sent yet'
                      : 'Last Reminded: ${DateFormat('dd MMM, hh:mm a').format(tenant.lastReminded!)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 11),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tenant.received ? Colors.green[50] : Colors.amber[50],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: tenant.received ? Colors.green : Colors.amber!,
                    ),
                  ),
                  child: Text(
                    tenant.received ? 'RECEIVED' : 'DUE: ${tenant.dueDate}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color:
                          tenant.received ? Colors.green[800] : Colors.amber[900],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ActionChip(
                  avatar: Icon(
                    hasAgreement ? Icons.description : Icons.upload_file,
                    size: 14,
                    color: hasAgreement ? Colors.blue[800] : Colors.grey[700],
                  ),
                  label: Text(
                    hasAgreement
                        ? (tenant.agreementName ?? 'Agreement')
                        : 'Agreement',
                    style: const TextStyle(fontSize: 11),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  labelPadding:
                      const EdgeInsets.symmetric(horizontal: 6),
                  onPressed: onManageAgreement,
                ),
                ActionChip(
                  avatar: const Icon(Icons.history, size: 14),
                  label: Text(
                    'History (${tenant.history.length})',
                    style: const TextStyle(fontSize: 11),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  labelPadding:
                      const EdgeInsets.symmetric(horizontal: 6),
                  onPressed: onViewHistory,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (!tenant.received) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPreviewAndSend,
                      icon: const Icon(Icons.send, size: 14),
                      label: const Text('Preview & Send',
                          style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: tenant.received ? null : onMarkReceived,
                    icon: Icon(
                        tenant.received ? Icons.check_circle : Icons.mark_email_read,
                        size: 14),
                    label: Text(tenant.received ? 'Paid' : 'Mark Received',
                        style: const TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
