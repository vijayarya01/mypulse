import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

enum ExpenseCategory {
  groceries('Groceries', Icons.shopping_basket_outlined),
  dining('Dining & Cafe', Icons.restaurant_outlined),
  utilities('Utilities & Bills', Icons.bolt_outlined),
  transport('Transport & Fuel', Icons.directions_car_outlined),
  rent('Rent & Housing', Icons.home_work_outlined),
  shopping('Shopping', Icons.shopping_bag_outlined),
  healthcare('Healthcare', Icons.local_hospital_outlined),
  travel('Travel', Icons.flight_takeoff_outlined),
  subscriptions('Subscriptions', Icons.subscriptions_outlined),
  other('Other', Icons.category_outlined);

  const ExpenseCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

class NewExpenseDraft {
  const NewExpenseDraft({
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.isCredit,
    this.eventHead,
  });

  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final bool isCredit;
  final String? eventHead;
}

Future<NewExpenseDraft?> showAddExpenseSheet(
  BuildContext context, {
  List<String> existingEventHeads = const [],
}) {
  return showModalBottomSheet<NewExpenseDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _AddExpenseSheet(existingEventHeads: existingEventHeads),
  );
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({required this.existingEventHeads});
  final List<String> existingEventHeads;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _eventHeadController = TextEditingController();

  ExpenseCategory _selectedCategory = ExpenseCategory.groceries;
  DateTime _selectedDate = DateTime.now();
  bool _isCredit = false;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _eventHeadController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final rawAmount = double.tryParse(_amountController.text.trim());
    if (rawAmount == null || rawAmount <= 0) return;

    final title = _titleController.text.trim().isEmpty
        ? (_isCredit ? 'Income' : _selectedCategory.label)
        : _titleController.text.trim();
    final eventHead = _eventHeadController.text.trim();

    Navigator.of(context).pop(
      NewExpenseDraft(
        title: title,
        amount: rawAmount,
        category: _selectedCategory,
        date: _selectedDate,
        isCredit: _isCredit,
        eventHead: eventHead.isEmpty ? null : eventHead,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateText = DateFormat('dd MMM yyyy').format(_selectedDate);
    final modeTitle = _isCredit ? 'Add Income' : 'Add Expense';
    final saveLabel = _isCredit ? 'Save Income' : 'Save Expense';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/mypulse_logo.png',
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        _isCredit
                            ? Icons.arrow_downward_rounded
                            : Icons.account_balance_wallet_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    modeTitle,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Chip(
                    label: Text(_isCredit ? 'Income' : 'Expense'),
                    backgroundColor: _isCredit
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEE2E2),
                    labelStyle: TextStyle(
                      color: _isCredit
                          ? const Color(0xFF166534)
                          : const Color(0xFF991B1B),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    side: BorderSide.none,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Debit (Expense)'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Credit (Income)'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 16),
                  ),
                ],
                selected: {_isCredit},
                onSelectionChanged: (s) => setState(() => _isCredit = s.first),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: _isCredit ? 'Income Amount (INR)' : 'Expense Amount (INR)',
                  prefixText: '₹ ',
                  border: const OutlineInputBorder(),
                ),
                validator: (val) {
                  final parsed = double.tryParse((val ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _isCredit ? 'Source / Note (optional)' : 'Merchant or note (optional)',
                  hintText: _isCredit
                      ? 'e.g. Salary, Consulting, Rent'
                      : 'e.g. BigBasket, UHBVN, Petrol',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _isCredit ? 'Income Category' : 'Expense Category',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ExpenseCategory.values.map((cat) {
                  final selected = cat == _selectedCategory;
                  return ChoiceChip(
                    avatar: Icon(cat.icon, size: 18),
                    label: Text(cat.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text('Date: $dateText'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _eventHeadController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Event / Trip tag (optional)',
                  hintText: 'e.g. December Trip, Home Setup',
                  border: OutlineInputBorder(),
                ),
              ),
              if (widget.existingEventHeads.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: widget.existingEventHeads.take(5).map((tag) {
                    return ActionChip(
                      label: Text(tag),
                      onPressed: () => _eventHeadController.text = tag,
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check),
                label: Text(saveLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
