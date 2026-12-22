import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/tenant_history_entry.dart';
import '../models/tenant_profile.dart';

Future<void> showTenantRentReminderSheet(
  BuildContext context, {
  required TenantProfile tenant,
  ValueChanged<TenantHistoryEntry>? onReminderSent,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _TenantRentReminderSheet(
      tenant: tenant,
      onReminderSent: onReminderSent,
    ),
  );
}

class _TenantRentReminderSheet extends StatefulWidget {
  const _TenantRentReminderSheet({
    required this.tenant,
    this.onReminderSent,
  });

  final TenantProfile tenant;
  final ValueChanged<TenantHistoryEntry>? onReminderSent;

  @override
  State<_TenantRentReminderSheet> createState() => _TenantRentReminderSheetState();
}

class _TenantRentReminderSheetState extends State<_TenantRentReminderSheet> {
  static const List<String> _months = [
    'January 2027',
    'December 2026',
    'November 2026',
    'October 2026',
    'February 2027',
  ];

  late String _selectedMonth;
  late final TextEditingController _rentCtrl;
  final TextEditingController _elecCtrl = TextEditingController(text: '0');
  final TextEditingController _maintCtrl = TextEditingController(text: '0');
  final TextEditingController _othersCtrl = TextEditingController(text: '0');

  double _total = 0.0;

  @override
  void initState() {
    super.initState();
    _selectedMonth = 'December 2026';
    _rentCtrl = TextEditingController(
      text: widget.tenant.monthlyRent.toStringAsFixed(0),
    );
    _recompute();
  }

  @override
  void dispose() {
    _rentCtrl.dispose();
    _elecCtrl.dispose();
    _maintCtrl.dispose();
    _othersCtrl.dispose();
    super.dispose();
  }

  double _parseNum(String text) => double.tryParse(text.trim()) ?? 0.0;

  void _recompute() {
    setState(() {
      _total = _parseNum(_rentCtrl.text) +
          _parseNum(_elecCtrl.text) +
          _parseNum(_maintCtrl.text) +
          _parseNum(_othersCtrl.text);
    });
  }

  String _buildMessage() {
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final rent = _parseNum(_rentCtrl.text);
    final elec = _parseNum(_elecCtrl.text);
    final maint = _parseNum(_maintCtrl.text);
    final others = _parseNum(_othersCtrl.text);
    return '''Hi ${widget.tenant.fullName},
Friendly rent reminder for ${widget.tenant.unitLabel} — $_selectedMonth:
• Monthly Rent: ${inr.format(rent)}
• Electricity Bill: ${inr.format(elec)}
• Maintenance / Security: ${inr.format(maint)}
• Others: ${inr.format(others)}
---------------------------
Total Payable: ${inr.format(_total)}
Due by: Day ${widget.tenant.rentDueDay}
Thank you!''';
  }

  void _recordAndClose(String channel) {
    final entry = TenantHistoryEntry(
      id: 'rem_${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      type: 'reminder',
      title: 'Rent Reminder ($_selectedMonth)',
      amount: _total,
      channel: channel,
      note: 'Sent via $channel',
    );
    widget.onReminderSent?.call(entry);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Reminder prepared via $channel for ${widget.tenant.fullName}'),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
        ),
      );
  }

  String get _digitsPhone =>
      '${widget.tenant.countryCode}${widget.tenant.phone}'.replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _sendWhatsApp() async {
    final msg = Uri.encodeComponent(_buildMessage());
    final uri = Uri.parse('https://wa.me/$_digitsPhone?text=$msg');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    _recordAndClose('WhatsApp');
  }

  Future<void> _sendSms() async {
    final msg = Uri.encodeComponent(_buildMessage());
    final uri = Uri.parse('sms:${widget.tenant.countryCode}${widget.tenant.phone}?body=$msg');
    await launchUrl(uri);
    _recordAndClose('SMS');
  }

  Future<void> _sendEmail() async {
    final subject = Uri.encodeComponent('Rent Reminder — $_selectedMonth (${widget.tenant.unitLabel})');
    final body = Uri.encodeComponent(_buildMessage());
    final uri = Uri.parse('mailto:${widget.tenant.email}?subject=$subject&body=$body');
    await launchUrl(uri);
    _recordAndClose('Email');
  }

  Future<void> _shareOther() async {
    await Share.share(_buildMessage(), subject: 'Rent Reminder — $_selectedMonth');
    _recordAndClose('Share');
  }

  Future<void> _copyOnly() async {
    await Clipboard.setData(ClipboardData(text: _buildMessage()));
    _recordAndClose('Clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Send Rent Reminder',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.tenant.fullName} · ${widget.tenant.unitLabel}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedMonth,
              decoration: const InputDecoration(
                labelText: 'Billing Month',
                border: OutlineInputBorder(),
              ),
              items: _months
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedMonth = v);
              },
            ),
            const SizedBox(height: 12),
            _numField(_rentCtrl, 'Monthly Rent'),
            const SizedBox(height: 10),
            _numField(_elecCtrl, 'Electricity Bill'),
            const SizedBox(height: 10),
            _numField(_maintCtrl, 'Maintenance / Security'),
            const SizedBox(height: 10),
            _numField(_othersCtrl, 'Others'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text(
                    'Total Payable',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    inr.format(_total),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _sendWhatsApp,
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('WhatsApp'),
                ),
                OutlinedButton.icon(
                  onPressed: _sendSms,
                  icon: const Icon(Icons.sms_outlined, size: 18),
                  label: const Text('SMS'),
                ),
                OutlinedButton.icon(
                  onPressed: _sendEmail,
                  icon: const Icon(Icons.email_outlined, size: 18),
                  label: const Text('Email'),
                ),
                OutlinedButton.icon(
                  onPressed: _shareOther,
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Share'),
                ),
                TextButton.icon(
                  onPressed: _copyOnly,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (_) => _recompute(),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '₹ ',
        border: const OutlineInputBorder(),
      ),
    );
  }
}
