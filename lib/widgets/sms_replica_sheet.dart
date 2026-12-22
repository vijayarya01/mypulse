import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/zero_loss_sms_parser.dart';

Future<void> showSmsReplicaSheet(
  BuildContext context, {
  required ParsedTransactionAlert alert,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _SmsReplicaSheet(alert: alert),
  );
}

class _SmsReplicaSheet extends StatelessWidget {
  const _SmsReplicaSheet({required this.alert});
  final ParsedTransactionAlert alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final dtFmt = DateFormat('dd MMM yyyy · hh:mm a');
    final accent = alert.isCredit ? const Color(0xFF166534) : const Color(0xFF991B1B);
    final bg = alert.isCredit ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: bg,
                child: Icon(
                  alert.isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.counterparty,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${alert.typeLabel} · ${alert.paymentMode}',
                      style: theme.textTheme.bodySmall?.copyWith(color: accent, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Text(
                '${alert.isCredit ? '+' : '-'}${inr.format(alert.amount)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(avatar: const Icon(Icons.sms_outlined, size: 16), label: Text(alert.sourceChannel)),
              Chip(avatar: const Icon(Icons.badge_outlined, size: 16), label: Text(alert.senderId)),
              Chip(avatar: const Icon(Icons.schedule_outlined, size: 16), label: Text(dtFmt.format(alert.occurredAt))),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Exact Original Message Replica',
            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: SelectableText(
              alert.rawMessage,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.45),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: alert.rawMessage));
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Original message copied'),
                    duration: Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy Exact Message'),
          ),
        ],
      ),
    );
  }
}
