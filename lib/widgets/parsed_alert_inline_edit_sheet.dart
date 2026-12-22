import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ParsedAlertEditResult {
  const ParsedAlertEditResult({
    required this.merchant,
    required this.amount,
    required this.category,
  });

  final String merchant;
  final double amount;
  final String category;
}

Future<ParsedAlertEditResult?> showParsedAlertInlineEditSheet({
  required BuildContext context,
  required String initialMerchant,
  required double initialAmount,
  required List<String> categories,
  String? initialCategory,
}) {
  final resolvedCategory =
      (initialCategory != null && categories.contains(initialCategory))
          ? initialCategory
          : (categories.isNotEmpty ? categories.first : 'Other');

  return showModalBottomSheet<ParsedAlertEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) => _ParsedAlertInlineEditSheet(
      initialMerchant: initialMerchant,
      initialAmount: initialAmount,
      categories: categories,
      initialCategory: resolvedCategory,
    ),
  );
}

class _ParsedAlertInlineEditSheet extends StatefulWidget {
  const _ParsedAlertInlineEditSheet({
    required this.initialMerchant,
    required this.initialAmount,
    required this.categories,
    required this.initialCategory,
  });

  final String initialMerchant;
  final double initialAmount;
  final List<String> categories;
  final String initialCategory;

  @override
  State<_ParsedAlertInlineEditSheet> createState() =>
      _ParsedAlertInlineEditSheetState();
}

class _ParsedAlertInlineEditSheetState
    extends State<_ParsedAlertInlineEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _merchantController;
  late final TextEditingController _amountController;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _merchantController = TextEditingController(text: widget.initialMerchant);
    final formatted = widget.initialAmount % 1 == 0
        ? widget.initialAmount.toStringAsFixed(0)
        : widget.initialAmount.toStringAsFixed(2);
    _amountController = TextEditingController(text: formatted);
    _selectedCategory = widget.initialCategory;
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final parsedAmount = double.parse(_amountController.text.trim());
    Navigator.of(context).pop(
      ParsedAlertEditResult(
        merchant: _merchantController.text.trim(),
        amount: parsedAmount,
        category: _selectedCategory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final mediaQuery = MediaQuery.of(context);
    final clampedScale = mediaQuery.textScaler.scale(1.0).clamp(1.0, 1.35);

    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: TextScaler.linear(clampedScale)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, viewInsets.bottom + 20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Text(
                  'Fix parsed alert',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Update merchant, amount, or category before confirming.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _merchantController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Merchant or payee',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a merchant name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR)',
                    prefixText: 'INR ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.categories.map((category) {
                    final selected = category == _selectedCategory;
                    return ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = category),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Save & confirm'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
