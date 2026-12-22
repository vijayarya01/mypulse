import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

class ImportedPulseCsvRow {
  final String title;
  final double amount;
  final DateTime date;
  final bool isCredit;
  final String category;
  final String eventHead;

  const ImportedPulseCsvRow({
    required this.title,
    required this.amount,
    required this.date,
    required this.isCredit,
    required this.category,
    required this.eventHead,
  });
}

class PrivacyDataView extends StatefulWidget {
  final String Function() buildFullExportCsv;
  final String Function() buildPrintableSummaryText;
  final void Function(List<ImportedPulseCsvRow> rows) onImportRows;

  const PrivacyDataView({
    super.key,
    required this.buildFullExportCsv,
    required this.buildPrintableSummaryText,
    required this.onImportRows,
  });

  static const String csvTemplateHeader =
      'date,type,title,amount,category,event_head';

  static const String csvTemplateBody =
      'date,type,title,amount,category,event_head\n'
      '2026-12-01,income,Salary (Genpact),145000,Salary,Monthly\n'
      '2026-12-02,expense,BigBasket Groceries,3240,Groceries,Home\n'
      '2026-12-03,expense,UHBVN Electricity Bill,2180,Utilities & Bills,Home\n'
      '2026-12-04,expense,Fuel Refill,1850,Transport & Fuel,Commute\n'
      '2026-12-05,income,Rental Income - Flat 2B,18000,Rent & Housing,Tenants\n'
      '2026-12-06,expense,Burger King Karnal,490,Dining & Cafe,Personal\n'
      '2026-12-07,expense,Netflix Subscription,649,Subscriptions,Digital\n'
      '2026-12-08,expense,Pharmacy Checkup,920,Healthcare,Family\n'
      '2026-12-09,expense,Winter Clothes,3499,Shopping,Family\n'
      '2026-12-10,expense,Highway Toll FASTag,450,Travel,Trip\n';

  @override
  State<PrivacyDataView> createState() => _PrivacyDataViewState();
}

class _PrivacyDataViewState extends State<PrivacyDataView> {
  String _statusMessage = '';

  Future<void> _exportCsv() async {
    final csv = widget.buildFullExportCsv();
    try {
      final bytes = Uint8List.fromList(utf8.encode(csv));
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            mimeType: 'text/csv',
            name: 'mypulse_export_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv',
          ),
        ],
        text: 'MyPulse full data export (Income, Expenses & Tenants)',
      );
      setState(() => _statusMessage = 'CSV export opened in Share/Download.');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
      setState(() => _statusMessage = 'CSV copied to clipboard (ready to save as .csv).');
    }
  }

  Future<void> _exportPdfSummary() async {
    final report = widget.buildPrintableSummaryText();
    try {
      final bytes = Uint8List.fromList(utf8.encode(report));
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            mimeType: 'text/plain',
            name: 'mypulse_report_${DateFormat('yyyyMMdd').format(DateTime.now())}.txt',
          ),
        ],
        text: 'MyPulse printable summary (use Print -> Save as PDF).',
      );
      setState(() => _statusMessage = 'Report ready — choose Print -> Save as PDF.');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: report));
      setState(() => _statusMessage = 'Summary report copied to clipboard for PDF printing.');
    }
  }

  Future<void> _downloadTemplate() async {
    const content = PrivacyDataView.csvTemplateBody;
    try {
      final bytes = Uint8List.fromList(utf8.encode(content));
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            mimeType: 'text/csv',
            name: 'mypulse_import_template.csv',
          ),
        ],
        text: 'MyPulse CSV Import Template',
      );
      setState(() => _statusMessage = 'Template downloaded/shared.');
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: content));
      setState(() => _statusMessage = 'CSV template copied to clipboard.');
    }
  }

  Future<void> _uploadCsv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final raw = file.bytes != null ? utf8.decode(file.bytes!, allowMalformed: true) : '';
    if (raw.trim().isEmpty) {
      setState(() => _statusMessage = 'Selected CSV file is empty.');
      return;
    }

    final lines = const LineSplitter().convert(raw);
    if (lines.length < 2) {
      setState(() => _statusMessage = 'CSV must contain a header row and at least 1 data row.');
      return;
    }

    final imported = <ImportedPulseCsvRow>[];
    for (var i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final cols = line.split(',');
      if (cols.length < 5) continue;
      final date = DateTime.tryParse(cols[0].trim()) ?? DateTime.now();
      final type = cols[1].trim().toLowerCase();
      final title = cols[2].trim();
      final amount = double.tryParse(cols[3].trim()) ?? 0.0;
      final category = cols[4].trim().isEmpty ? 'Other' : cols[4].trim();
      final eventHead = cols.length > 5 && cols[5].trim().isNotEmpty ? cols[5].trim() : 'CSV Import';
      if (title.isEmpty || amount <= 0) continue;

      imported.add(
        ImportedPulseCsvRow(
          title: title,
          amount: amount,
          date: date,
          isCredit: type == 'income' || type == 'credit',
          category: category,
          eventHead: eventHead,
        ),
      );
    }

    if (imported.isEmpty) {
      setState(() => _statusMessage = 'No valid rows found. Check template format.');
      return;
    }

    widget.onImportRows(imported);
    setState(() => _statusMessage = 'Imported ${imported.length} transaction(s) from ${file.name}.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Privacy & Data', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(
          'Your financial records and tenant history stay on your device. Export anytime or bulk-import via CSV.',
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Export Data', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Download all Income, Expense, and Tenant records (including active & previous history).'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _exportCsv,
                      icon: const Icon(Icons.table_chart_outlined),
                      label: const Text('Export CSV'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _exportPdfSummary,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Export PDF Report'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Import Transactions (CSV)', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Use the predefined template aligned to all MyPulse categories: Groceries, Dining & Cafe, Utilities & Bills, Transport & Fuel, Rent & Housing, Shopping, Healthcare, Travel, Subscriptions, Other.',
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const SelectableText(
                    PrivacyDataView.csvTemplateHeader,
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _downloadTemplate,
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Download Template'),
                    ),
                    FilledButton.icon(
                      onPressed: _uploadCsv,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Upload CSV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_statusMessage.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_statusMessage, style: TextStyle(color: theme.colorScheme.onSecondaryContainer)),
            ),
          ),
        ],
      ],
    );
  }
}
