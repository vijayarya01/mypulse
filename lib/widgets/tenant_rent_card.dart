import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mypulse/models/tenant_rent.dart';

class TenantRentCard extends StatelessWidget {
  final TenantRent tenant;
  final VoidCallback onTogglePayment;
  final VoidCallback onViewAgreement;

  const TenantRentCard({
    super.key,
    required this.tenant,
    required this.onTogglePayment,
    required this.onViewAgreement,
  });

  @override
  Widget build(BuildContext context) {
    final inrFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );

    final hasAgreement = (tenant.agreementName ?? '').isNotEmpty ||
        (tenant.agreementPath ?? '').isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.indigo.shade100,
                  child: Text(
                    tenant.roomNumber,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tenant.tenantName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Room ${tenant.roomNumber}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  inrFormat.format(tenant.totalDue),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.indigo,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tenant.received ? Colors.green[50] : Colors.amber[50],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tenant.received ? Colors.green : Colors.amber),
                  ),
                  child: Text(
                    tenant.received ? 'RECEIVED' : 'DUE: ${tenant.dueDate}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: tenant.received ? Colors.green[800] : Colors.amber[900],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                if (hasAgreement)
                  TextButton.icon(
                    onPressed: onViewAgreement,
                    icon: const Icon(Icons.description, size: 18),
                    label: Text(
                      hasAgreement
                          ? (tenant.agreementName ?? 'Agreement')
                          : 'Agreement',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.indigo,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  )
                else
                  Text(
                    'No agreement attached',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: onTogglePayment,
                  icon: Icon(
                    tenant.received ? Icons.undo : Icons.check_circle,
                    size: 18,
                  ),
                  label: Text(
                    tenant.received ? 'Mark Unpaid' : 'Mark Paid',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        tenant.received ? Colors.grey[200] : Colors.green,
                    foregroundColor:
                        tenant.received ? Colors.black87 : Colors.white,
                    elevation: 0,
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
