import 'package:file_picker/file_picker.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/mypulse_models.dart';
import 'models/app_section.dart';
import 'services/bank_sms_parser.dart';
import 'widgets/analytics_section.dart';
import 'widgets/filter_bar.dart';
import 'widgets/tenant_rent_card.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyPulseApp());
}

class MyPulseApp extends StatefulWidget {
  const MyPulseApp({super.key});

  @override
  State<MyPulseApp> createState() => _MyPulseAppState();
}

class _MyPulseAppState extends State<MyPulseApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('mypulse_theme_mode') ?? 'system';
    setState(() {
      _themeMode = saved == 'light'
          ? ThemeMode.light
          : saved == 'dark'
              ? ThemeMode.dark
              : ThemeMode.system;
    });
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    final val = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
            ? 'dark'
            : 'system';
    await prefs.setString('mypulse_theme_mode', val);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyPulse',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D9488),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D9488),
        brightness: Brightness.dark,
      ),
      home: MyPulseHome(
        themeMode: _themeMode,
        onChangeThemeMode: _setThemeMode,
      ),
    );
  }
}

class MyPulseHome extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChangeThemeMode;

  const MyPulseHome({
    super.key,
    required this.themeMode,
    required this.onChangeThemeMode,
  });

  @override
  State<MyPulseHome> createState() => _MyPulseHomeState();
}

class _MyPulseHomeState extends State<MyPulseHome>
    with WidgetsBindingObserver {
  static const String _storageKey = 'mypulse_flutter_v5';

  int _tabIndex = 0;
  bool _consentAccepted = false;
  bool _androidListenerGranted = false;
  bool _batteryUnrestricted = true;
  static const MethodChannel _androidSystemChannel =
      MethodChannel('com.osvah.mypulse/android_system');
  bool _isExporting = false;
  double? _monthlyBudget; // null = Not set by user
  String? _lastAutoBanner;
  Timer? _bannerTimer;

  void _triggerAutoBanner(String msg) {
    _bannerTimer?.cancel();
    setState(() => _lastAutoBanner = msg);
    _bannerTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _lastAutoBanner = null);
      }
    });
  }

  String _selectedMonth = 'ALL';
  String _selectedMode = 'ALL';
  String _selectedType = 'ALL';
  String _selectedEventHead = 'ALL';
  String _sortBy = 'date_desc';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  StreamSubscription<ServiceNotificationEvent>? _notifSub;
  StreamSubscription<Uri>? _deepLinkSub;
  final AppLinks _appLinks = AppLinks();

  List<TransactionItem> _transactions = [];
  List<BillReminder> _reminders = [];
  List<TenantRentItem> _tenants = [];

  final _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadState();
    _initDeepLinks();
    _initAndroidNotificationListener();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notifSub?.cancel();
    _deepLinkSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !kIsWeb &&
        Platform.isAndroid) {
      _initAndroidNotificationListener();
    }
  }

  List<String> get _availableMonths {
    final set = <String>{'ALL'};
    for (final tx in _transactions) {
      if (tx.date.length >= 7) set.add(tx.date.substring(0, 7));
    }
    final list = set.where((e) => e != 'ALL').toList()
      ..sort((a, b) => b.compareTo(a));
    return ['ALL', ...list];
  }

  List<String> get _availableEventHeads {
    final set = <String>{'ALL'};
    for (final tx in _transactions) {
      if (tx.eventHead.trim().isNotEmpty) {
        set.add(tx.eventHead.trim());
      }
    }
    final list = set.where((e) => e != 'ALL').toList()..sort();
    return ['ALL', ...list];
  }

  List<TransactionItem> get _monthScopedTransactions {
    if (_selectedMonth == 'ALL') return _transactions;
    return _transactions
        .where((t) => t.date.startsWith(_selectedMonth))
        .toList();
  }

  List<TransactionItem> get _filteredTransactions {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _monthScopedTransactions.where((t) {
      final modeMatch = _selectedMode == 'ALL' ||
          t.mode.toLowerCase() == _selectedMode.toLowerCase();
      if (!modeMatch) return false;

      final typeMatch = _selectedType == 'ALL' || t.type == _selectedType;
      if (!typeMatch) return false;

      final eventMatch = _selectedEventHead == 'ALL' ||
          t.eventHead.trim().toLowerCase() ==
              _selectedEventHead.trim().toLowerCase();
      if (!eventMatch) return false;

      if (q.isEmpty) return true;
      final hay =
          '${t.payee} ${t.bank} ${t.category} ${t.mode} ${t.eventHead} ${t.description} ${t.rawSms}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();

    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'date_asc':
          return a.date.compareTo(b.date);
        case 'amount_desc':
          return b.amount.compareTo(a.amount);
        case 'amount_asc':
          return a.amount.compareTo(b.amount);
        case 'date_desc':
        default:
          return b.date.compareTo(a.date);
      }
    });
    return filtered;
  }

  bool get _hasActiveFilters =>
      _selectedMonth != 'ALL' ||
      _selectedMode != 'ALL' ||
      _selectedType != 'ALL' ||
      _selectedEventHead != 'ALL' ||
      _sortBy != 'date_desc' ||
      _searchQuery.trim().isNotEmpty;

  void _resetFilters() {
    setState(() {
      _selectedMonth = 'ALL';
      _selectedMode = 'ALL';
      _selectedType = 'ALL';
      _selectedEventHead = 'ALL';
      _sortBy = 'date_desc';
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final consent = prefs.getBool('${_storageKey}_consent') ?? false;
    final budget = prefs.getDouble('${_storageKey}_budget');
    final rawTx = prefs.getString('${_storageKey}_tx');
    final rawRem = prefs.getString('${_storageKey}_rem');
    final rawTen = prefs.getString('${_storageKey}_tenants');

    setState(() {
      _consentAccepted = consent;
      _monthlyBudget = (budget != null && budget > 0) ? budget : null;
      _transactions = rawTx != null
          ? (jsonDecode(rawTx) as List)
              .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
              .toList()
          : _defaultTransactions();
      _reminders = rawRem != null
          ? (jsonDecode(rawRem) as List)
              .map((e) => BillReminder.fromJson(e as Map<String, dynamic>))
              .toList()
          : _defaultReminders();
      _tenants = rawTen != null
          ? (jsonDecode(rawTen) as List)
              .map((e) => TenantRentItem.fromJson(e as Map<String, dynamic>))
              .toList()
          : _defaultTenants();
    });
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_storageKey}_consent', _consentAccepted);
    if (_monthlyBudget != null && _monthlyBudget! > 0) {
      await prefs.setDouble('${_storageKey}_budget', _monthlyBudget!);
    } else {
      await prefs.remove('${_storageKey}_budget');
    }
    await prefs.setString(
      '${_storageKey}_tx',
      jsonEncode(_transactions.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      '${_storageKey}_rem',
      jsonEncode(_reminders.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      '${_storageKey}_tenants',
      jsonEncode(_tenants.map((e) => e.toJson()).toList()),
    );
  }

  List<TransactionItem> _defaultTransactions() => [
        TransactionItem(
          id: 'tx-1',
          payee: 'Swiggy',
          mode: 'UPI',
          amount: 485,
          date: '2026-12-01',
          category: 'Food & Dining',
          type: 'debit',
          bank: 'HDFC Bank',
          description: 'Dinner order',
          rawSms:
              'Sent Rs.485.00 from HDFC Bank A/C *4821 via UPI to Swiggy on 01-12-26.',
        ),
        TransactionItem(
          id: 'tx-2',
          payee: 'Monthly Salary',
          mode: 'NetBanking',
          amount: 85000,
          date: '2026-12-01',
          category: 'Salary',
          type: 'credit',
          bank: 'HDFC Bank',
          description: 'December salary credit',
          rawSms:
              'INR 85,000.00 credited to HDFC Bank A/c *4821 towards Salary on 01-12-26.',
        ),
        TransactionItem(
          id: 'tx-3',
          payee: 'Blinkit',
          mode: 'UPI',
          amount: 1120,
          date: '2026-11-30',
          category: 'Groceries',
          type: 'debit',
          bank: 'HDFC Bank',
          description: 'Weekly fruits & milk',
          rawSms:
              'Rs.1120.00 debited from HDFC Bank A/c *4821 via UPI to Blinkit on 30-11-26.',
        ),
        TransactionItem(
          id: 'tx-4',
          payee: 'Amazon India',
          mode: 'Credit Card',
          amount: 4599,
          date: '2026-11-29',
          category: 'Shopping',
          type: 'debit',
          bank: 'ICICI Bank',
          rawSms:
              'ICICI Bank Credit Card XX9012 debited for INR 4,599.00 at Amazon India on 29-11-26.',
        ),
      ];

  List<BillReminder> _defaultReminders() => [
        BillReminder(
          id: 'rem-1',
          title: 'HDFC Credit Card Bill',
          amount: 14250,
          dueDate: '2026-12-03',
          mode: 'NetBanking',
        ),
        BillReminder(
          id: 'rem-2',
          title: 'Airtel Fiber Broadband',
          amount: 1179,
          dueDate: '2026-12-05',
          mode: 'UPI',
        ),
      ];

  List<TenantRentItem> _defaultTenants() => [
        TenantRentItem(
          id: 'ten-1',
          name: 'Rahul Sharma',
          floor: '1st Floor',
          phone: '9876543210',
          dueDate: '2026-11-28',
          rent: 14000,
          electricity: 1650,
          maintenance: 500,
          other: 0,
          received: false,
          lastReminded: '2026-11-29',
        ),
        TenantRentItem(
          id: 'ten-2',
          name: 'Priya Verma',
          floor: '2nd Floor',
          phone: '9811223344',
          dueDate: '2026-12-05',
          rent: 12500,
          electricity: 1280,
          maintenance: 500,
          other: 200,
          received: false,
        ),
      ];

  // --------------------------------------------------------------------------
  // FAST CLIPBOARD PARSER WITH RETRY (FIXES STALE/DELAYED COPY-PASTE)
  // --------------------------------------------------------------------------

  Future<void> _pasteAndParseFromClipboard() async {
    String text = '';
    for (int attempt = 0; attempt < 3; attempt++) {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      text = data?.text?.trim() ?? '';
      if (text.isNotEmpty) break;
      await Future.delayed(const Duration(milliseconds: 120));
    }

    if (text.isEmpty) {
      _showSnack(
        'Clipboard is empty. Copy a bank SMS first, then tap Paste Clipboard.',
        isError: true,
      );
      return;
    }

    final parsed = BankSmsParser.parse(text);
    if (parsed == null || parsed.isOtpBlocked) {
      _showSnack(
        'Security Guard: OTP or non-transaction text blocked.',
        isError: true,
      );
      return;
    }
    if (parsed.amount <= 0) {
      _showSnack(
        'Could not detect ₹ amount in clipboard text. Opening SMS Parser...',
        isError: true,
      );
      _openSmsParserDialog(initialSms: text);
      return;
    }

    _ingestIncomingSms(text, sourceLabel: 'Clipboard', allowDuplicate: true);
  }

  // --------------------------------------------------------------------------
  // BUDGET DIALOG (FIXES HARDCODED 45000 BUDGET)
  // --------------------------------------------------------------------------

  void _openBudgetDialog() {
    final ctrl = TextEditingController(
      text: _monthlyBudget != null ? _monthlyBudget!.toStringAsFixed(0) : '',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Monthly Spending Budget'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Monthly Budget (₹)',
            hintText: 'Leave empty to clear budget',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.trim());
              setState(() {
                _monthlyBudget = (val != null && val > 0) ? val : null;
              });
              _saveState();
              Navigator.pop(ctx);
              _showSnack(_monthlyBudget != null
                  ? 'Monthly budget set to ${_inrFormat.format(_monthlyBudget)}'
                  : 'Monthly budget cleared.');
            },
            child: const Text('Save Budget'),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // ADD / EDIT INCOME & EXPENSE MODAL (WITH OPTIONAL DESCRIPTION)
  // --------------------------------------------------------------------------

  void _openTransactionFormDialog({
    required String defaultType, // 'debit' | 'credit'
    TransactionItem? existing,
  }) {
    final isEdit = existing != null;
    String type = existing?.type ?? defaultType;
    final payeeCtrl = TextEditingController(text: existing?.payee ?? '');
    final amountCtrl = TextEditingController(
        text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final dateCtrl = TextEditingController(
        text: existing?.date ??
            DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final bankCtrl =
        TextEditingController(text: existing?.bank ?? 'Manual Entry');
    final eventCtrl = TextEditingController(text: existing?.eventHead ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    String mode = existing?.mode ?? 'UPI';
    String category = existing?.category ??
        (type == 'credit' ? 'Salary' : 'Food & Dining');

    const debitCategories = [
      'Food & Dining',
      'Groceries',
      'Shopping',
      'Bills & Utilities',
      'Transport',
      'Other',
    ];
    const creditCategories = [
      'Salary',
      'Rental Income',
      'Income / Refund',
      'Business / Consulting',
      'Other',
    ];
    const modes = ['UPI', 'Credit Card', 'Debit Card', 'NetBanking', 'AutoPay'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cats = type == 'credit' ? creditCategories : debitCategories;
          if (!cats.contains(category)) category = cats.first;

          return AlertDialog(
            title: Text(isEdit
                ? 'Edit ${type == 'credit' ? 'Income' : 'Expense'}'
                : type == 'credit'
                    ? 'Add Monthly Income'
                    : 'Log Expense'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'debit', label: Text('Expense')),
                      ButtonSegment(value: 'credit', label: Text('Income')),
                    ],
                    selected: {type},
                    onSelectionChanged: (sel) {
                      setModalState(() {
                        type = sel.first;
                        category = type == 'credit'
                            ? creditCategories.first
                            : debitCategories.first;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: payeeCtrl,
                    decoration: InputDecoration(
                      labelText: type == 'credit'
                          ? 'Income Source (e.g. Salary, Rent)'
                          : 'Payee / Merchant',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Amount (₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: dateCtrl,
                          readOnly: true,
                          onTap: () async {
                            final initial =
                                DateTime.tryParse(dateCtrl.text.trim()) ??
                                    DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: initial,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setModalState(() {
                                dateCtrl.text =
                                    DateFormat('yyyy-MM-dd').format(picked);
                              });
                            }
                          },
                          decoration: const InputDecoration(
                            labelText: 'Date (YYYY-MM-DD)',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: cats
                              .map((c) => DropdownMenuItem(
                                  value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: modes.contains(mode) ? mode : modes.first,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Mode',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: modes
                              .map((m) => DropdownMenuItem(
                                  value: m, child: Text(m)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => mode = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bankCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Bank / Account Label',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                  controller: eventCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Event / Head Tag (Optional)',
                    hintText: 'e.g. Marriage, Home Renovation, Travel',
                    prefixIcon: Icon(Icons.label_outline, size: 18),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: ['Marriage', 'Home Renovation', 'Medical', 'Travel']
                      .map((tag) => ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(tag, style: const TextStyle(fontSize: 11)),
                            onPressed: () =>
                                setModalState(() => eventCtrl.text = tag),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description / Notes (Optional)',
                      hintText: 'Add reference note, invoice #, or purpose...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final payee = payeeCtrl.text.trim();
                  final amount =
                      double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                  if (payee.isEmpty || amount <= 0) {
                    _showSnack('Enter a valid source/payee and ₹ amount.',
                        isError: true);
                    return;
                  }
                  final date = dateCtrl.text.trim().isEmpty
                      ? DateFormat('yyyy-MM-dd').format(DateTime.now())
                      : dateCtrl.text.trim();
                  final bank = bankCtrl.text.trim().isEmpty
                      ? 'Manual Entry'
                      : bankCtrl.text.trim();
                  final desc = descCtrl.text.trim();
                    final eventHead = eventCtrl.text.trim();

                  setState(() {
                    if (isEdit) {
                      final idx = _transactions
                          .indexWhere((e) => e.id == existing.id);
                      if (idx != -1) {
                        _transactions[idx] = existing.copyWith(
                          payee: payee,
                          amount: amount,
                          date: date,
                          category: category,
                          mode: mode,
                          type: type,
                          bank: bank,
                          description: desc,
                            eventHead: eventHead,
                          );
                      }
                    } else {
                      _transactions.insert(
                        0,
                        TransactionItem(
                          id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
                          payee: payee,
                          mode: mode,
                          amount: amount,
                          date: date,
                          category: category,
                          type: type,
                          bank: bank,
                          description: desc,
                            eventHead: eventHead,
                            rawSms:
                              'Manual ${type == 'credit' ? 'income' : 'expense'}: $payee (${_inrFormat.format(amount)})',
                        ),
                      );
                    }
                  });
                  _saveState();
                  Navigator.pop(ctx);
                  _showSnack(isEdit
                      ? 'Updated $payee'
                      : 'Saved ${type == 'credit' ? 'income' : 'expense'}: $payee');
                },
                child: Text(isEdit ? 'Update' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --------------------------------------------------------------------------
  // ADD / EDIT / DELETE BILL & EMI REMINDERS
  // --------------------------------------------------------------------------

  void _openBillReminderDialog({BillReminder? existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
        text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final dueCtrl = TextEditingController(
        text: existing?.dueDate ??
            DateFormat('yyyy-MM-dd').format(DateTime.now()));
    String mode = existing?.mode ?? 'UPI';
    const modes = ['UPI', 'NetBanking', 'Credit Card', 'AutoPay'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(isEdit ? 'Edit Bill Reminder' : 'Add Bill / EMI Reminder'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bill / EMI Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dueCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Due Date (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: modes.contains(mode) ? mode : 'UPI',
                  decoration: const InputDecoration(
                    labelText: 'Payment Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: modes
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => mode = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (title.isEmpty || amt <= 0) {
                  _showSnack('Enter bill title and valid amount.',
                      isError: true);
                  return;
                }
                setState(() {
                  if (isEdit) {
                    final idx =
                        _reminders.indexWhere((r) => r.id == existing.id);
                    if (idx != -1) {
                      _reminders[idx] = BillReminder(
                        id: existing.id,
                        title: title,
                        amount: amt,
                        dueDate: dueCtrl.text.trim(),
                        mode: mode,
                        paid: existing.paid,
                      );
                    }
                  } else {
                    _reminders.insert(
                      0,
                      BillReminder(
                        id: 'rem-${DateTime.now().millisecondsSinceEpoch}',
                        title: title,
                        amount: amt,
                        dueDate: dueCtrl.text.trim(),
                        mode: mode,
                      ),
                    );
                  }
                });
                _saveState();
                Navigator.pop(ctx);
                _showSnack(isEdit ? 'Updated bill reminder' : 'Added bill reminder');
              },
              child: Text(isEdit ? 'Update' : 'Save Bill'),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // CSV EXPORT & JSON BACKUP
  // --------------------------------------------------------------------------

  String _escapeCsvField(String value) {
    final sanitized = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (sanitized.contains(',') || sanitized.contains('"')) {
      return '"${sanitized.replaceAll('"', '""')}"';
    }
    return sanitized;
  }

  Future<void> _exportTransactionsCsv() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final rows = <String>[
        'ID,Date,Payee,Category,Payment Mode,Type,Amount (INR),Bank,Description,Raw SMS',
      ];
      for (final tx in _transactions) {
        rows.add([
          _escapeCsvField(tx.id),
          _escapeCsvField(tx.date),
          _escapeCsvField(tx.payee),
          _escapeCsvField(tx.category),
          _escapeCsvField(tx.mode),
          _escapeCsvField(tx.type),
          tx.amount.toStringAsFixed(2),
          _escapeCsvField(tx.bank),
          _escapeCsvField(tx.description),
          _escapeCsvField(tx.rawSms),
        ].join(','));
      }
      final csvContent = rows.join('\n');
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'mypulse_transactions_$stamp.csv';

      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: csvContent));
        _showSnack('CSV copied to clipboard (Web mode).');
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(csvContent, flush: true);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv', name: fileName)],
        subject: 'MyPulse Transaction Ledger ($stamp)',
        text: 'MyPulse CSV export (${_transactions.length} transactions).',
      );
    } catch (e) {
      _showSnack('Could not export CSV: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportFullJsonBackup() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final backupPayload = {
        'app': 'MyPulse by Osvah Technology',
        'schemaVersion': 2,
        'exportedAt': DateTime.now().toIso8601String(),
        'monthlyBudget': _monthlyBudget,
        'transactions': _transactions.map((e) => e.toJson()).toList(),
        'reminders': _reminders.map((e) => e.toJson()).toList(),
        'tenants': _tenants.map((e) => e.toJson()).toList(),
      };

      final jsonString =
          const JsonEncoder.withIndent('  ').convert(backupPayload);
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'mypulse_backup_$stamp.json';

      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: jsonString));
        _showSnack('JSON backup copied to clipboard (Web mode).');
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(jsonString, flush: true);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json', name: fileName)],
        subject: 'MyPulse Full JSON Backup ($stamp)',
        text: 'Local backup of MyPulse transactions, reminders, and tenants.',
      );
    } catch (e) {
      _showSnack('Could not export JSON backup: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // --------------------------------------------------------------------------
  // ANDROID NOTIFICATION LISTENER & IOS DEEP LINKS
  // --------------------------------------------------------------------------

  Future<void> _initAndroidNotificationListener() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final granted = await NotificationListenerService.isPermissionGranted();
    bool batteryOk = true;
    try {
      batteryOk = await _androidSystemChannel
              .invokeMethod<bool>('isBatteryOptimizationIgnored') ??
          true;
    } catch (_) {}

    if (mounted) {
      setState(() {
        _androidListenerGranted = granted;
        _batteryUnrestricted = batteryOk;
      });
    }
    if (granted && _notifSub == null) {
      _startListeningNotifications();
    }
  }

  Future<void> _requestAndroidNotificationAccess() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _androidSystemChannel.invokeMethod('requestPostNotifications');
    } catch (_) {}

    final granted = await NotificationListenerService.requestPermission();
    setState(() => _androidListenerGranted = granted);
    if (granted) {
      _startListeningNotifications();
      _showSnack('Live bank notification tracking enabled!');
      if (!_batteryUnrestricted) {
        try {
          await _androidSystemChannel
              .invokeMethod('requestIgnoreBatteryOptimizations');
        } catch (_) {}
      }
    }
  }

  void _startListeningNotifications() {
    _notifSub?.cancel();
    _notifSub = NotificationListenerService.notificationsStream.listen(
      (ServiceNotificationEvent event) {
        if (event.hasRemoved == true) return;
        final pkg = (event.packageName ?? '').toLowerCase();

        // Ignore own app notifications, system UI, and non-financial messaging apps (Row 39)
        if (pkg == 'com.osvah.mypulse' ||
            pkg == 'android' ||
            pkg == 'com.android.systemui' ||
            pkg.contains('whatsapp') ||
            pkg.contains('telegram') ||
            pkg.contains('instagram') ||
            pkg.contains('facebook') ||
            pkg.contains('snapchat') ||
            pkg.contains('youtube') ||
            pkg.contains('chrome')) {
          return;
        }

        // Accept Samsung/Google Messages, RCS, SMS organizers, and UPI/Bank alert packages;
        // BankSmsParser strictly validates financial context, currency & debit/credit verbs.
        final content = (event.content ?? '').trim();
        final title = (event.title ?? '').trim();
        if (content.isEmpty) return;

        _ingestIncomingSms(
          content,
          sender: title,
          sourceLabel: 'Android Alert',
        );
      },
      onError: (_) {
        _notifSub = null;
      },
    );
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) _handleDeepLink(initialUri);
      _deepLinkSub = _appLinks.uriLinkStream.listen(_handleDeepLink);
    } catch (_) {}
  }

  void _handleDeepLink(Uri uri) {
    final sms = uri.queryParameters['sms'] ??
        uri.queryParameters['text'] ??
        uri.queryParameters['body'];
    final sender = uri.queryParameters['sender'] ?? '';
    if (sms != null && sms.trim().isNotEmpty) {
      _ingestIncomingSms(sms, sender: sender, sourceLabel: 'iOS Shortcut');
    }
  }

  void _ingestIncomingSms(
    String rawSms, {
    String sender = '',
    String sourceLabel = 'Manual',
    bool allowDuplicate = false,
  }) {
    final parsed = BankSmsParser.parse(rawSms, sender: sender);
    if (parsed == null || parsed.isOtpBlocked || parsed.amount <= 0) return;
    if (!allowDuplicate &&
        _transactions.any((t) =>
            t.rawSms.trim() == rawSms.trim() && t.date == parsed.date)) {
      return;
    }

    final tx = TransactionItem(
      id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
      payee: parsed.payee,
      mode: parsed.mode,
      amount: parsed.amount,
      date: parsed.date,
      category: parsed.category,
      type: parsed.type,
      bank: parsed.bank,
      rawSms: rawSms.trim(),
    );

    setState(() {
      _transactions.insert(0, tx);
    });
    _triggerAutoBanner(
      '${_inrFormat.format(tx.amount)} (${tx.payee} • ${tx.mode}) captured via $sourceLabel',
    );
    _saveState();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  // --------------------------------------------------------------------------
  // TENANT RENT REMINDER MODAL & ADD TENANT DIALOG
  // --------------------------------------------------------------------------

  String _composeTenantReminderText(TenantRentItem t) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isOverdue = t.dueDate.compareTo(todayStr) < 0 && !t.received;
    return [
      'Hi ${t.name},',
      isOverdue
          ? 'Gentle reminder: Your monthly rent & utility payment for *${t.floor}* (due on ${t.dueDate}) is overdue.'
          : 'Friendly reminder: Your monthly rent & utility payment for *${t.floor}* is due on *${t.dueDate}*.',
      '',
      '*Payment Breakdown:*',
      '• Monthly Rent: ${_inrFormat.format(t.rent)}',
      if (t.electricity > 0)
        '• Electricity Bill: ${_inrFormat.format(t.electricity)}',
      if (t.maintenance > 0)
        '• Maintenance: ${_inrFormat.format(t.maintenance)}',
      if (t.other > 0) '• Other Charges: ${_inrFormat.format(t.other)}',
      '------------------------',
      '*Total Payable: ${_inrFormat.format(t.totalDue)}*',
      if ((t.reminderNote ?? '').trim().isNotEmpty) ...[
        '',
        '*Note:* ${t.reminderNote!.trim()}',
      ],
      '',
      'Please share the UPI payment screenshot once transferred. Thank you!',
    ].join('\n');
  }

  String _normalizeIndianPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 ? '91$digits' : digits;
  }

  void _openTenantPreviewModal(TenantRentItem tenant) {
    final msgCtrl =
        TextEditingController(text: _composeTenantReminderText(tenant));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rent Reminder • ${tenant.name}',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${tenant.floor} • +91 ${tenant.phone} • Total: ${_inrFormat.format(tenant.totalDue)}',
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 10,
                style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  labelText: 'Editable WhatsApp / SMS Message',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: msgCtrl.text));
                      _showSnack('Reminder message copied!');
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy Text'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A)),
                    onPressed: () async {
                      final phone = _normalizeIndianPhone(tenant.phone);
                      final encoded = Uri.encodeComponent(msgCtrl.text);
                      final waUri =
                          Uri.parse('https://wa.me/$phone?text=$encoded');
                      if (await canLaunchUrl(waUri)) {
                        await launchUrl(waUri,
                            mode: LaunchMode.externalApplication);
                      } else {
                        _showSnack('Could not open WhatsApp on this device.',
                            isError: true);
                      }
                      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                      setState(() {
                        tenant.lastReminded = today;
                        tenant.history.insert(
                          0,
                          TenantHistoryEntry(
                            id: 'hist-${DateTime.now().millisecondsSinceEpoch}',
                            date: today,
                            type: 'reminder',
                            amount: tenant.totalDue,
                            note: 'WhatsApp reminder (${tenant.floor})',
                          ),
                        );
                      });
                      _saveState();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.chat, size: 16),
                    label: const Text('Send WhatsApp'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5)),
                    onPressed: () async {
                      final cleanPhone =
                          tenant.phone.replaceAll(RegExp(r'\D'), '');
                      final encoded = Uri.encodeComponent(msgCtrl.text);
                      final smsUri =
                          Uri.parse('sms:$cleanPhone?body=$encoded');
                      if (await canLaunchUrl(smsUri)) {
                        await launchUrl(smsUri);
                      } else {
                        _showSnack('Could not launch SMS app.', isError: true);
                      }
                      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                      setState(() {
                        tenant.lastReminded = today;
                        tenant.history.insert(
                          0,
                          TenantHistoryEntry(
                            id: 'hist-${DateTime.now().millisecondsSinceEpoch}',
                            date: today,
                            type: 'reminder',
                            amount: tenant.totalDue,
                            note: 'SMS reminder (${tenant.floor})',
                          ),
                        );
                      });
                      _saveState();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.sms, size: 16),
                    label: const Text('Open SMS App'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const String _tenantDraftKey = '${_storageKey}_add_tenant_draft';

  Future<Map<String, String>> _loadTenantDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tenantDraftKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveTenantDraft(Map<String, String> draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tenantDraftKey, jsonEncode(draft));
  }

  Future<void> _clearTenantDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tenantDraftKey);
  }

  Future<bool> _confirmAndDeleteTenant(TenantRentItem tenant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Tenant'),
        content: Text(
          'Are you sure you want to delete the tenant?\n\n${tenant.name} (${tenant.floor})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    setState(() {
      _tenants.removeWhere((item) => item.id == tenant.id);
    });
    await _saveState();
    _showSnack('Deleted tenant: ${tenant.name}');
    return true;
  }

  Future<bool> _markNoLongerTenant(TenantRentItem tenant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('No Longer Tenant'),
        content: Text(
          'Move ${tenant.name} (${tenant.floor}) to Previous Tenant History?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    setState(() {
      tenant.isFormerTenant = true;
      tenant.vacatedDate = today;
      tenant.history.insert(
        0,
        TenantHistoryEntry(
          id: 'hist-${DateTime.now().millisecondsSinceEpoch}',
          date: today,
          type: 'status',
          amount: tenant.totalDue,
          note: 'Marked as No Longer Tenant (vacated $today)',
        ),
      );
    });
    await _saveState();
    _showSnack('${tenant.name} moved to Previous Tenant History.');
    return true;
  }

  void _openAddTenantDialog() => _openTenantDialog();

  Future<void> _openTenantDialog({TenantRentItem? existing}) async {
    final isEdit = existing != null;
    final draft = isEdit ? <String, String>{} : await _loadTenantDraft();

    final nameCtrl = TextEditingController(
      text: existing?.name ?? draft['name'] ?? '',
    );
    final floorCtrl = TextEditingController(
      text: existing?.floor ??
          ((draft['floor'] ?? '').isNotEmpty ? draft['floor']! : 'Ground Floor'),
    );
    final phoneCtrl = TextEditingController(
      text: existing?.phone ?? draft['phone'] ?? '',
    );
    final dueCtrl = TextEditingController(
      text: existing?.dueDate ??
          ((draft['dueDate'] ?? '').isNotEmpty
              ? draft['dueDate']!
              : DateFormat('yyyy-MM-dd').format(DateTime.now())),
    );
    final rentCtrl = TextEditingController(
      text: existing != null && existing.rent > 0
          ? existing.rent.toStringAsFixed(0)
          : (draft['rent'] ?? ''),
    );
    final elecCtrl = TextEditingController(
      text: existing != null
          ? existing.electricity.toStringAsFixed(0)
          : ((draft['electricity'] ?? '').isNotEmpty ? draft['electricity']! : '0'),
    );
    final maintCtrl = TextEditingController(
      text: existing != null
          ? existing.maintenance.toStringAsFixed(0)
          : ((draft['maintenance'] ?? '').isNotEmpty ? draft['maintenance']! : '0'),
    );
    final otherCtrl = TextEditingController(
      text: existing != null
          ? existing.other.toStringAsFixed(0)
          : ((draft['other'] ?? '').isNotEmpty ? draft['other']! : '0'),
    );
    final noteCtrl = TextEditingController(
      text: existing?.reminderNote ?? draft['reminderNote'] ?? '',
    );

    void persistDraftIfNew() {
      if (isEdit) return;
      _saveTenantDraft({
        'name': nameCtrl.text,
        'floor': floorCtrl.text,
        'phone': phoneCtrl.text,
        'dueDate': dueCtrl.text,
        'rent': rentCtrl.text,
        'electricity': elecCtrl.text,
        'maintenance': maintCtrl.text,
        'other': otherCtrl.text,
        'reminderNote': noteCtrl.text,
      });
    }

    final currencyInputFormatter =
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'));

    double computeTotal() {
      final r = double.tryParse(rentCtrl.text.trim()) ?? 0;
      final e = double.tryParse(elecCtrl.text.trim()) ?? 0;
      final m = double.tryParse(maintCtrl.text.trim()) ?? 0;
      final o = double.tryParse(otherCtrl.text.trim()) ?? 0;
      return r + e + m + o;
    }

    Future<void> pickContact(StateSetter setModalState) async {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        _showSnack('Contacts permission is required to pick a tenant.',
            isError: true);
        return;
      }
      final contact = await FlutterContacts.openExternalPick();
      if (contact == null) return;

      final fullContact =
          await FlutterContacts.getContact(contact.id) ?? contact;
      var rawPhone = fullContact.phones.isNotEmpty
          ? fullContact.phones.first.number
          : '';
      final digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
      if (digitsOnly.length > 10 && digitsOnly.startsWith('91')) {
        rawPhone = digitsOnly.substring(digitsOnly.length - 10);
      } else if (digitsOnly.length == 11 && digitsOnly.startsWith('0')) {
        rawPhone = digitsOnly.substring(1);
      } else {
        rawPhone = digitsOnly;
      }

      setModalState(() {
        if (fullContact.displayName.trim().isNotEmpty) {
          nameCtrl.text = fullContact.displayName.trim();
        }
        if (rawPhone.isNotEmpty) {
          phoneCtrl.text = rawPhone;
        }
      });
    }

    Future<void> pickDueDate(
        BuildContext dialogCtx, StateSetter setModalState) async {
      final initial = DateTime.tryParse(dueCtrl.text.trim()) ?? DateTime.now();
      final picked = await showDatePicker(
        context: dialogCtx,
        initialDate: initial,
        firstDate: DateTime(2024),
        lastDate: DateTime(2035),
      );
      if (picked != null) {
        setModalState(() {
          dueCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
        });
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final totalDue = computeTotal();
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            title: Text(
              isEdit ? 'Edit Tenant Rent Reminder' : 'Add Tenant Rent Reminder',
            ),
            content: SizedBox(
              width: 460,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 340;
                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) => persistDraftIfNew(),
                          decoration: InputDecoration(
                            labelText: 'Tenant Name *',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: 'Pick from Contacts',
                              icon: const Icon(Icons.contacts_outlined),
                              onPressed: () async {
                                await pickContact(setModalState);
                                persistDraftIfNew();
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (isNarrow) ...[
                          TextField(
                            controller: floorCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Floor / Unit',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Mobile / WhatsApp',
                              prefixText: '+91 ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: floorCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Floor / Unit',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Mobile / WhatsApp',
                                    prefixText: '+91 ',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        if (isNarrow) ...[
                          TextField(
                            controller: rentCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [currencyInputFormatter],
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Monthly Rent (₹) *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: dueCtrl,
                            readOnly: true,
                            onTap: () => pickDueDate(ctx, setModalState),
                            decoration: const InputDecoration(
                              labelText: 'Due Date (YYYY-MM-DD)',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: rentCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [currencyInputFormatter],
                                  onChanged: (_) => setModalState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Monthly Rent (₹) *',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: dueCtrl,
                                  readOnly: true,
                                  onTap: () => pickDueDate(ctx, setModalState),
                                  decoration: const InputDecoration(
                                    labelText: 'Due Date (YYYY-MM-DD)',
                                    border: OutlineInputBorder(),
                                    suffixIcon:
                                        Icon(Icons.calendar_today, size: 18),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        if (isNarrow) ...[
                          TextField(
                            controller: elecCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [currencyInputFormatter],
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Electricity (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: maintCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [currencyInputFormatter],
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Maintenance (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: otherCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [currencyInputFormatter],
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Other (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: elecCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [currencyInputFormatter],
                                  onChanged: (_) => setModalState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Electricity (₹)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: maintCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [currencyInputFormatter],
                                  onChanged: (_) => setModalState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Maintenance (₹)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: otherCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [currencyInputFormatter],
                                  onChanged: (_) => setModalState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Other (₹)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: noteCtrl,
                          maxLines: 2,
                          onChanged: (_) => persistDraftIfNew(),
                          decoration: const InputDecoration(
                            labelText: 'Additional Reminder Note (Optional)',
                            hintText: 'Included when sending rent reminder...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4F46E5).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Auto-Calculated Total Rent',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _inrFormat.format(totalDue),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4F46E5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            actions: [
              if (isEdit) ...[
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                  onPressed: () async {
                    final deleted = await _confirmAndDeleteTenant(existing);
                    if (deleted && ctx.mounted) {
                      Navigator.pop(ctx);
                    }
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete Tenant'),
                ),
                if (!existing.isFormerTenant)
                  TextButton.icon(
                    onPressed: () async {
                      final moved = await _markNoLongerTenant(existing);
                      if (moved && ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                    },
                    icon: const Icon(Icons.person_off_outlined, size: 18),
                    label: const Text('No Longer Tenant'),
                  ),
              ] else
                TextButton(
                  onPressed: () async {
                    await _clearTenantDraft();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Discard Draft'),
                ),
              TextButton(
                onPressed: () {
                  persistDraftIfNew();
                  Navigator.pop(ctx);
                },
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final rent = double.tryParse(rentCtrl.text.trim()) ?? 0;
                  final phone = phoneCtrl.text.trim();
                  if (name.isEmpty || rent <= 0) {
                    _showSnack('Enter tenant name and monthly rent.',
                        isError: true);
                    return;
                  }
                  if (phone.isNotEmpty && phone.length != 10) {
                    _showSnack('Enter a valid 10-digit mobile number.',
                        isError: true);
                    return;
                  }
                  final updatedItem = TenantRentItem(
                    id: existing?.id ??
                        'ten-${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    floor: floorCtrl.text.trim().isEmpty
                        ? 'Unit'
                        : floorCtrl.text.trim(),
                    phone: phone,
                    dueDate: dueCtrl.text.trim(),
                    rent: rent,
                    electricity: double.tryParse(elecCtrl.text.trim()) ?? 0,
                    maintenance: double.tryParse(maintCtrl.text.trim()) ?? 0,
                    other: double.tryParse(otherCtrl.text.trim()) ?? 0,
                    received: existing?.received ?? false,
                    lastReminded: existing?.lastReminded,
                    agreementPath: existing?.agreementPath,
                    agreementName: existing?.agreementName,
                    reminderNote: noteCtrl.text.trim(),
                    isFormerTenant: existing?.isFormerTenant ?? false,
                    vacatedDate: existing?.vacatedDate,
                    history: existing?.history,
                  );

                  setState(() {
                    if (isEdit) {
                      final idx =
                          _tenants.indexWhere((item) => item.id == existing.id);
                      if (idx != -1) {
                        _tenants[idx] = updatedItem;
                      }
                    } else {
                      _tenants.insert(0, updatedItem);
                    }
                  });
                  if (!isEdit) {
                    await _clearTenantDraft();
                  }
                  await _saveState();
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnack(
                    isEdit
                        ? 'Updated tenant rent card for $name'
                        : 'Added tenant rent card for $name',
                  );
                },
                child: Text(isEdit ? 'Update Tenant' : 'Save Tenant'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --------------------------------------------------------------------------
  // SMS PARSER DIALOG (WITH CLEAR BUTTON) & RAW SMS INSPECTOR
  // --------------------------------------------------------------------------

  void _openSmsParserDialog({String initialSms = ''}) {
    final smsCtrl = TextEditingController(text: initialSms);
    final senderCtrl = TextEditingController();
    ParsedSmsResult? preview =
        initialSms.isNotEmpty ? BankSmsParser.parse(initialSms) : null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void reparse() {
            setModalState(() {
              preview = BankSmsParser.parse(
                smsCtrl.text,
                sender: senderCtrl.text,
              );
            });
          }

          return AlertDialog(
            title: const Text('Parse Bank SMS'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      ActionChip(
                        label: const Text('HDFC UPI'),
                        onPressed: () {
                          senderCtrl.text = 'JX-HDFCBK-T';
                          smsCtrl.text =
                              'Sent Rs.645.00 from HDFC Bank A/C *4821 via UPI to Swiggy on 01-12-26. Ref No 633519028412.';
                          reparse();
                        },
                      ),
                      ActionChip(
                        label: const Text('Test OTP Guard'),
                        onPressed: () {
                          senderCtrl.text = 'HDFC-OTP';
                          smsCtrl.text =
                              '482910 is your OTP for HDFC Bank login. Do not share.';
                          reparse();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: senderCtrl,
                    onChanged: (_) => reparse(),
                    decoration: const InputDecoration(
                      labelText: 'Sender ID (Optional)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: smsCtrl,
                    maxLines: 3,
                    onChanged: (_) => reparse(),
                    decoration: const InputDecoration(
                      labelText: 'Paste Bank SMS',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (preview != null && preview!.isOtpBlocked)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Security Guard: OTP / verification message detected and blocked automatically.',
                        style: TextStyle(fontSize: 12),
                      ),
                    )
                  else if (preview != null && preview!.amount > 0)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Detected: ${_inrFormat.format(preview!.amount)} • ${preview!.payee}\nMode: ${preview!.mode} | Bank: ${preview!.bank} | ${preview!.type.toUpperCase()}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  senderCtrl.clear();
                  smsCtrl.clear();
                  setModalState(() => preview = null);
                },
                icon: const Icon(Icons.clear_all, size: 16),
                label: const Text('Clear'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (preview == null ||
                      preview!.isOtpBlocked ||
                      preview!.amount <= 0) {
                    _showSnack('Enter a valid transaction SMS first.',
                        isError: true);
                    return;
                  }
                  _ingestIncomingSms(
                    smsCtrl.text,
                    sender: senderCtrl.text,
                    sourceLabel: 'Manual Parser',
                    allowDuplicate: true,
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Save Entry'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openRawSmsDialog(TransactionItem tx) {
    final isCredit = tx.type == 'credit';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: (isCredit ? Colors.green : Colors.teal)
                  .withValues(alpha: 0.14),
              child: Icon(
                isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                color: isCredit ? Colors.green : Colors.teal,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tx.payee,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${isCredit ? '+' : '-'}${_inrFormat.format(tx.amount)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isCredit ? Colors.green : null,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tx.bank, style: const TextStyle(fontSize: 11)),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tx.mode, style: const TextStyle(fontSize: 11)),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label:
                        Text(tx.category, style: const TextStyle(fontSize: 11)),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tx.date, style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
              if (tx.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Description / Note',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(tx.description, style: const TextStyle(fontSize: 13)),
              ],
              const SizedBox(height: 14),
              const Text(
                'Original Bank SMS / Alert',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(ctx).colorScheme.outlineVariant,
                  ),
                ),
                child: SelectableText(
                  tx.rawSms.isNotEmpty
                      ? tx.rawSms
                      : 'No raw SMS recorded for this entry.',
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: 'monospace',
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openTransactionFormDialog(
                  defaultType: tx.type, existing: tx);
            },
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit'),
          ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: tx.rawSms));
              Navigator.pop(ctx);
              _showSnack('Original bank SMS copied to clipboard!');
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy SMS'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // DEDICATED SECTION: PARSED SMS GROUPED BY SENDER / BANK
  // --------------------------------------------------------------------------

  Widget _buildParsedSmsBySenderCard(List<TransactionItem> sourceTx) {
    final Map<String, List<TransactionItem>> grouped = {};
    for (final tx in sourceTx) {
      final key = tx.bank.trim().isEmpty ? 'Other Sender' : tx.bank.trim();
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    final groups = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Parsed SMS by Sender / Bank',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      AppSection.activityAndBills.filterHint,
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${groups.length} Senders',
                      style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (groups.isEmpty)
              const Text(
                'No parsed SMS entries in this view.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              )
            else
              ...groups.map((entry) {
                final senderName = entry.key;
                final items = entry.value;
                final totalDebit = items
                    .where((t) => t.type == 'debit')
                    .fold<double>(0, (s, t) => s + t.amount);
                final totalCredit = items
                    .where((t) => t.type == 'credit')
                    .fold<double>(0, (s, t) => s + t.amount);

                return ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.teal.withValues(alpha: 0.14),
                    child: const Icon(Icons.account_balance,
                        size: 16, color: Colors.teal),
                  ),
                  title: Text(
                    senderName,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${items.length} SMS • Spent ${_inrFormat.format(totalDebit)}${totalCredit > 0 ? ' • In ${_inrFormat.format(totalCredit)}' : ''}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: IconButton(
                    tooltip: AppSection.activityAndBills.filterTooltip,
                    icon: const Icon(Icons.filter_list, size: 18),
                    onPressed: () {
                      setState(() {
                        _searchQuery = senderName;
                        _searchController.text = senderName;
                        _tabIndex = 1;
                      });
                    },
                  ),
                  children: [
                    ...items.take(5).map((tx) => ListTile(
                          dense: true,
                          onTap: () => _openRawSmsDialog(tx),
                          title: Text(tx.payee,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${tx.mode} • ${tx.date}',
                              style: const TextStyle(fontSize: 11)),
                          trailing: Text(
                            '${tx.type == 'credit' ? '+' : '-'}${_inrFormat.format(tx.amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: tx.type == 'credit' ? Colors.green : null,
                            ),
                          ),
                        )),
                    if (items.length > 5)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _searchQuery = senderName;
                              _searchController.text = senderName;
                              _tabIndex = 1;
                            });
                          },
                          icon: const Icon(Icons.open_in_new, size: 14),
                          label: Text(
                            'View all ${items.length} events from $senderName',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildEventHeadSummaryCard(List<TransactionItem> sourceTx) {
    final Map<String, List<TransactionItem>> grouped = {};
    for (final tx in sourceTx) {
      final tag = tx.eventHead.trim();
      if (tag.isEmpty) continue;
      grouped.putIfAbsent(tag, () => []).add(tx);
    }
    if (grouped.isEmpty) return const SizedBox.shrink();

    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Event / Head Summary',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      AppSection.activityAndBills.drillDownHint,
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${entries.length} Events',
                      style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...entries.map((entry) {
              final tag = entry.key;
              final items = entry.value;
              final spent = items
                  .where((t) => t.type == 'debit')
                  .fold<double>(0, (s, t) => s + t.amount);
              final received = items
                  .where((t) => t.type == 'credit')
                  .fold<double>(0, (s, t) => s + t.amount);

              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.indigo.withValues(alpha: 0.14),
                  child: const Icon(Icons.label, size: 16, color: Colors.indigo),
                ),
                title: Text(tag,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${items.length} entries • Spent ${_inrFormat.format(spent)}${received > 0 ? ' • In ${_inrFormat.format(received)}' : ''}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () {
                  setState(() {
                    _selectedEventHead = tag;
                    _tabIndex = 1;
                  });
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _openDeviceSetupSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Demo Device Real-Time Setup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                '1. Samsung Galaxy Z Fold 7 (Google Play Safe)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Text(
                'Uses NotificationListenerService (zero READ_SMS permission). Grant Notification Access below and set Battery to Unrestricted in Samsung Settings.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              if (!kIsWeb && Platform.isAndroid)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _requestAndroidNotificationAccess();
                  },
                  icon: Icon(_androidListenerGranted
                      ? Icons.check_circle
                      : Icons.notifications_active),
                  label: Text(_androidListenerGranted
                      ? 'Notification Access Active'
                      : 'Enable Fold 7 Auto-Tracking'),
                ),
              const Divider(height: 24),
              const Text(
                '2. Apple iPhone 13 (App Store Safe)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Text(
                'Open iOS Shortcuts → Automation → + → Message (contains "debited") → Run Immediately → Add action "Open URLs":\nmypulse://parse?sms=[Shortcut Input]',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                      const ClipboardData(text: 'mypulse://parse?sms='));
                  Navigator.pop(ctx);
                  _showSnack('Copied mypulse://parse?sms= to clipboard');
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy iOS Shortcut URL Scheme'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConsentGate() {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.teal.shade600,
                            child: const Icon(Icons.account_balance_wallet,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MyPulse',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              Text('by Osvah Technology',
                                  style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Privacy-First Transaction Parsing',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• MyPulse never reads personal chats or OTP codes.\n'
                        '• On Android, only bank SMS notification alerts are parsed locally on your device.\n'
                        '• On iOS, bank alerts are passed via your personal Apple Shortcut.\n'
                        '• You can erase all local data anytime in Settings.',
                        style: TextStyle(fontSize: 13, height: 1.45),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            setState(() => _consentAccepted = true);
                            _saveState();
                            if (!kIsWeb &&
                                Platform.isAndroid &&
                                !_androidListenerGranted) {
                              _requestAndroidNotificationAccess();
                            }
                          },
                          child: const Text('Accept & Continue'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_consentAccepted) return _buildConsentGate();

    final width = MediaQuery.of(context).size.width;
    final isFoldUnfoldedOrTablet = width >= 680;

    final monthTx = _monthScopedTransactions;
    final filteredTx = _filteredTransactions;

    final monthDebits = monthTx.where((t) => t.type == 'debit').toList();
    final totalSpent =
        monthDebits.fold<double>(0, (sum, t) => sum + t.amount);
    final totalIncome = monthTx
        .where((t) => t.type == 'credit')
        .fold<double>(0, (sum, t) => sum + t.amount);
    final pendingBills = _reminders.where((r) => !r.paid).toList();
    final pendingTenantRent = _tenants
        .where((t) => !t.isFormerTenant && !t.received)
        .fold<double>(0, (s, t) => s + t.totalDue);
    final totalDue =
        pendingBills.fold<double>(0, (sum, r) => sum + r.amount);

    final filterBar = TransactionFilterBar(
      selectedMonth: _selectedMonth,
      availableMonths: _availableMonths,
      onMonthChanged: (val) => setState(() => _selectedMonth = val),
      selectedMode: _selectedMode,
      onModeChanged: (val) => setState(() => _selectedMode = val),
      selectedType: _selectedType,
      onTypeChanged: (val) => setState(() => _selectedType = val),
      selectedEventHead: _selectedEventHead,
      availableEventHeads: _availableEventHeads,
      onEventHeadChanged: (val) => setState(() => _selectedEventHead = val),
      sortBy: _sortBy,
      onSortChanged: (val) => setState(() => _sortBy = val),
      searchController: _searchController,
      onSearchChanged: (val) => setState(() => _searchQuery = val),
      onClearFilters: _resetFilters,
      hasActiveFilters: _hasActiveFilters,
    );

    final budgetSubtitle = _monthlyBudget != null
        ? 'Budget: ${_inrFormat.format(_monthlyBudget)} (Tap to edit)'
        : 'Budget: Not Set (Tap to set)';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logomypulse.webp',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.monitor_heart_outlined,
                  color: Colors.teal,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('MyPulse',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isFoldUnfoldedOrTablet ? 'Fold Unfolded' : 'Mobile Safe',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Manual SMS Parser',
            icon: const Icon(Icons.sms_outlined),
            onPressed: () => _openSmsParserDialog(),
          ),
          IconButton(
            tooltip: 'Demo Device Setup',
            icon: const Icon(Icons.smartphone),
            onPressed: _openDeviceSetupSheet,
          ),
          PopupMenuButton<ThemeMode>(
            tooltip: 'Theme (System / Light / Dark)',
            icon: Icon(
              widget.themeMode == ThemeMode.light
                  ? Icons.light_mode
                  : widget.themeMode == ThemeMode.dark
                      ? Icons.dark_mode
                      : Icons.brightness_auto,
            ),
            onSelected: widget.onChangeThemeMode,
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: ThemeMode.system,
                child: Row(
                  children: [
                    Icon(Icons.brightness_auto, size: 18),
                    SizedBox(width: 8),
                    Text('System Default'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: ThemeMode.light,
                child: Row(
                  children: [
                    Icon(Icons.light_mode, size: 18),
                    SizedBox(width: 8),
                    Text('Light Theme'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: ThemeMode.dark,
                child: Row(
                  children: [
                    Icon(Icons.dark_mode, size: 18),
                    SizedBox(width: 8),
                    Text('Dark Theme'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pasteAndParseFromClipboard,
        icon: const Icon(Icons.content_paste_go),
        label: const Text('Paste Clipboard'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: AppSection.values
              .map(
                (section) => NavigationDestination(
                  icon: Icon(section.icon),
                  selectedIcon: Icon(section.selectedIcon),
                  label: section.label,
                ),
              )
              .toList(),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: [
            // TAB 0: OVERVIEW
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SizeTransition(sizeFactor: anim, child: child),
                  ),
                  child: _lastAutoBanner == null
                      ? const SizedBox.shrink()
                      : Card(
                          key: ValueKey(_lastAutoBanner),
                          color: Colors.teal.shade700,
                          child: ListTile(
                            leading: const Icon(Icons.check_circle,
                                color: Colors.white),
                            title: Text(
                              _lastAutoBanner!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                            trailing: IconButton(
                              icon:
                                  const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                _bannerTimer?.cancel();
                                setState(() => _lastAutoBanner = null);
                              },
                            ),
                          ),
                        ),
                ),
                if (!kIsWeb && Platform.isAndroid && !_androidListenerGranted)
                  Card(
                    color: Colors.amber.shade100,
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded,
                          color: Colors.black87),
                      title: const Text(
                        'Enable Notification Access for Live Fold 7 SMS Tracking',
                        style: TextStyle(
                            color: Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.bold),
                      ),
                      trailing: TextButton(
                        onPressed: _requestAndroidNotificationAccess,
                        child: const Text('Enable'),
                      ),
                    ),
                  ),
                // Quick Action Bar: + Expense & + Monthly Income
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            _openTransactionFormDialog(defaultType: 'debit'),
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                        label: const Text('Log Expense'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            _openTransactionFormDialog(defaultType: 'credit'),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Add Income'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                filterBar,
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: isFoldUnfoldedOrTablet ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: isFoldUnfoldedOrTablet ? 1.55 : 1.45,
                  children: [
                    _kpiCard(
                      'Total Spent',
                      _inrFormat.format(totalSpent),
                      budgetSubtitle,
                      onTap: _openBudgetDialog,
                    ),
                    _kpiCard(
                      'Monthly Income',
                      _inrFormat.format(totalIncome),
                      'Tap to add income',
                      onTap: () =>
                          _openTransactionFormDialog(defaultType: 'credit'),
                    ),
                    _kpiCard(
                      'Bills Due',
                      _inrFormat.format(totalDue),
                      '${pendingBills.length} pending',
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                    _kpiCard(
                      'Rent Receivable',
                      _inrFormat.format(pendingTenantRent),
                      '${_tenants.where((t) => !t.isFormerTenant && !t.received).length} tenants',
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                MyPulseAnalyticsSection(
                  debits: monthDebits,
                  isWideScreen: isFoldUnfoldedOrTablet,
                  inrFormat: _inrFormat,
                ),
                const SizedBox(height: 14),
                _buildParsedSmsBySenderCard(monthTx),
              const SizedBox(height: 14),
              _buildEventHeadSummaryCard(monthTx),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Matching Transactions (${filteredTx.length})',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _tabIndex = 1),
                      child: Text(AppSection.activityAndBills.openActionLabel),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (filteredTx.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No transactions match your current filter.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                else
                  ...filteredTx
                      .take(6)
                      .map((tx) => _txTile(tx, showActions: true)),
              ],
            ),

            // TAB 1: FULL LEDGER (WITH SORTING, FILTERING, EDIT & DELETE)
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: filterBar,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Showing ${filteredTx.length} of ${_transactions.length} entries',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Text(
                        'Net: ${_inrFormat.format(filteredTx.fold<double>(0, (s, t) => s + (t.type == 'credit' ? t.amount : -t.amount)))}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: filteredTx.isEmpty
                      ? const Center(
                          child: Text(
                            'No matching transactions found.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                          itemCount: filteredTx.length,
                          itemBuilder: (ctx, i) =>
                              _txTile(filteredTx[i], showActions: true),
                        ),
                ),
              ],
            ),

            // TAB 2: TENANT RENT REMINDERS & EDITABLE/DELETABLE BILL REMINDERS
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tenant Rent Payment Reminders',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Rent, Electricity, Maintenance & WhatsApp/SMS preview',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                      ),
                      onPressed: _openAddTenantDialog,
                      icon: const Icon(Icons.person_add, size: 16),
                      label: const Text('Add Tenant'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final activeTenants =
                        _tenants.where((t) => !t.isFormerTenant).toList();
                    final previousTenants =
                        _tenants.where((t) => t.isFormerTenant).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (activeTenants.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'No active tenants. Tap Add Tenant to create one.',
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >= 680;
                              const spacing = 12.0;
                              final cardWidth = isWide
                                  ? (constraints.maxWidth - spacing) / 2
                                  : constraints.maxWidth;

                              return Wrap(
                                spacing: spacing,
                                runSpacing: spacing,
                                children: activeTenants.map((t) {
                                  return SizedBox(
                                    width: cardWidth,
                                    child: TenantRentCard(
                                      tenant: t,
                                      inrFormat: _inrFormat,
                                      onPreviewAndSend: () =>
                                          _openTenantPreviewModal(t),
                                      onMarkReceived: () =>
                                          _markTenantReceived(t),
                                      onEdit: () =>
                                          _openTenantDialog(existing: t),
                                      onDelete: () =>
                                          _confirmAndDeleteTenant(t),
                                      onNoLongerTenant: () =>
                                          _markNoLongerTenant(t),
                                      onViewHistory: () =>
                                          _openTenantHistorySheet(t),
                                      onManageAgreement: () =>
                                          _manageTenantAgreement(t),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        if (previousTenants.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Card(
                            child: ExpansionTile(
                              leading: const Icon(Icons.history_edu),
                              title: const Text(
                                'Previous Tenant History',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${previousTenants.length} former tenant(s)',
                                style: const TextStyle(fontSize: 12),
                              ),
                              children: previousTenants.map((past) {
                                return ListTile(
                                  title: Text(
                                    past.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    '${past.floor} • Vacated: ${past.vacatedDate ?? 'N/A'} • ${past.history.length} log(s)',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _openTenantHistorySheet(past),
                                        child: const Text('History'),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Record',
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: Colors.red.shade700,
                                        ),
                                        onPressed: () =>
                                            _confirmAndDeleteTenant(past),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const Divider(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Bill & EMI Reminders',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openBillReminderDialog(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add Bill'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._reminders.map((r) => Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14)),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Due: ${r.dueDate} • ${r.mode} • ${_inrFormat.format(r.amount)}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            if (r.paid)
                              const Chip(label: Text('Paid ✓'))
                            else
                              FilledButton(
                                onPressed: () {
                                  setState(() {
                                    r.paid = true;
                                    _transactions.insert(
                                      0,
                                      TransactionItem(
                                        id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
                                        payee: r.title,
                                        mode: r.mode,
                                        amount: r.amount,
                                        date: DateFormat('yyyy-MM-dd')
                                            .format(DateTime.now()),
                                        category: 'Bills & Utilities',
                                        type: 'debit',
                                        bank: 'Bill Reminder',
                                        rawSms: 'Paid reminder: ${r.title}',
                                      ),
                                    );
                                  });
                                  _saveState();
                                },
                                child: const Text('Pay'),
                              ),
                            IconButton(
                              tooltip: 'Edit Bill',
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () =>
                                  _openBillReminderDialog(existing: r),
                            ),
                            IconButton(
                              tooltip: 'Delete Bill',
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () {
                                setState(() => _reminders
                                    .removeWhere((item) => item.id == r.id));
                                _saveState();
                                _showSnack('Deleted bill: ${r.title}');
                              },
                            ),
                          ],
                        ),
                      ),
                    )),
              ],
            ),

            // TAB 3: STORE COMPLIANCE, CSV/JSON EXPORT & DATA ERASURE
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Store Compliance & Privacy',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Text(
                          '• Zero READ_SMS permission in AndroidManifest.xml.\n'
                          '• Automatic OTP & verification code filtering.\n'
                          '• Local-only storage; zero financial SMS sent to external servers.',
                          style: TextStyle(fontSize: 13, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Data Portability & Backups',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Export ${_transactions.length} ledger transactions as a spreadsheet CSV or share a complete JSON snapshot.',
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed:
                                    _isExporting ? null : _exportTransactionsCsv,
                                icon: const Icon(Icons.table_view, size: 18),
                                label: const Text('Export CSV'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed:
                                    _isExporting ? null : _exportFullJsonBackup,
                                icon: const Icon(Icons.data_object, size: 18),
                                label: const Text('JSON Backup'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Erase All Local Data?'),
                        content: const Text(
                          'This permanently deletes all parsed SMS transactions, bill reminders, and tenant records from this device.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Confirm Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true) return;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();
                    setState(() {
                      _consentAccepted = false;
                      _monthlyBudget = null;
                      _transactions = _defaultTransactions();
                      _reminders = _defaultReminders();
                      _tenants = _defaultTenants();
                    });
                    _showSnack('All local data erased.');
                  },
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Delete Account & Erase All Local Data'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _markTenantReceived(TenantRentItem t) {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    setState(() {
      t.received = true;
      t.history.insert(
        0,
        TenantHistoryEntry(
          id: 'hist-${DateTime.now().millisecondsSinceEpoch}',
          date: today,
          type: 'payment',
          amount: t.totalDue,
          note: 'Rent marked received (${t.floor})',
        ),
      );
      _transactions.insert(
        0,
        TransactionItem(
          id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
          payee: 'Rent • ${t.name} (${t.floor})',
          mode: 'UPI',
          amount: t.totalDue,
          date: today,
          category: 'Rental Income',
          type: 'credit',
          bank: 'Rental Income',
          rawSms:
              'Rent received from ${t.name} (${t.floor}): ${_inrFormat.format(t.totalDue)}',
        ),
      );
    });
    _saveState();
    _showSnack('Logged ${_inrFormat.format(t.totalDue)} rental income!');
  }

  void _openTenantHistorySheet(TenantRentItem tenant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'History • ${tenant.name}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (tenant.received)
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => tenant.received = false);
                        _saveState();
                        setModalState(() {});
                        _showSnack('Reset ${tenant.name} for next rent cycle.');
                      },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('New Cycle'),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (tenant.history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No payments or reminders logged for this tenant yet.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: tenant.history.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, idx) {
                      final entry = tenant.history[idx];
                      final isPayment = entry.type == 'payment';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: (isPayment
                                  ? Colors.green
                                  : const Color(0xFF4F46E5))
                              .withValues(alpha: 0.14),
                          child: Icon(
                            isPayment ? Icons.check_circle : Icons.send,
                            size: 16,
                            color: isPayment
                                ? Colors.green
                                : const Color(0xFF4F46E5),
                          ),
                        ),
                        title: Text(
                          isPayment ? 'Rent Payment Received' : 'Reminder Sent',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${entry.date}${entry.note.isNotEmpty ? ' • ${entry.note}' : ''}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          _inrFormat.format(entry.amount),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isPayment ? Colors.green : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndSaveAgreement(TenantRentItem tenant) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
    );
    if (result == null || result.files.single.path == null) return;

    final sourceFile = File(result.files.single.path!);
    final fileName = result.files.single.name;
    final appDir = await getApplicationDocumentsDirectory();
    final agreementsDir = Directory('${appDir.path}/agreements');
    if (!await agreementsDir.exists()) {
      await agreementsDir.create(recursive: true);
    }

    final savedPath =
        '${agreementsDir.path}/${tenant.id}_${DateTime.now().millisecondsSinceEpoch}_$fileName';
    await sourceFile.copy(savedPath);

    setState(() {
      tenant.agreementPath = savedPath;
      tenant.agreementName = fileName;
    });
    _saveState();
    _showSnack('Attached rent agreement: $fileName');
  }

  Future<void> _manageTenantAgreement(TenantRentItem tenant) async {
    final hasFile = tenant.agreementPath != null &&
        tenant.agreementPath!.isNotEmpty &&
        await File(tenant.agreementPath!).exists();

    if (!hasFile) {
      await _pickAndSaveAgreement(tenant);
      return;
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rent Agreement • ${tenant.name}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              tenant.agreementName ?? 'Attached Document',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await Share.shareXFiles(
                      [XFile(tenant.agreementPath!)],
                      subject: 'Rent Agreement - ${tenant.name}',
                    );
                  },
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Open / Share Document'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _pickAndSaveAgreement(tenant);
                  },
                  icon: const Icon(Icons.upload_file, size: 16),
                  label: const Text('Replace File'),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700),
                  onPressed: () {
                    setState(() {
                      tenant.agreementPath = null;
                      tenant.agreementName = null;
                    });
                    _saveState();
                    Navigator.pop(ctx);
                    _showSnack('Removed rent agreement attachment.');
                  },
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Remove'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(String label, String value, String sub,
      {VoidCallback? onTap}) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 4),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.teal)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _txTile(TransactionItem tx, {bool showActions = true}) {
    final isCredit = tx.type == 'credit';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _openRawSmsDialog(tx),
        leading: CircleAvatar(
          backgroundColor:
              (isCredit ? Colors.green : Colors.teal).withValues(alpha: 0.14),
          child: Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color: isCredit ? Colors.green : Colors.teal,
            size: 18,
          ),
        ),
        title: Text(tx.payee,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${tx.bank} • ${tx.mode} • ${tx.category} • ${tx.date}${tx.eventHead.isNotEmpty ? ' • #${tx.eventHead}' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
            if (tx.description.isNotEmpty)
              Text(
                tx.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${isCredit ? '+' : '-'}${_inrFormat.format(tx.amount)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isCredit ? Colors.green : null,
              ),
            ),
            if (showActions) ...[
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () =>
                    _openTransactionFormDialog(defaultType: tx.type, existing: tx),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () {
                  setState(() =>
                      _transactions.removeWhere((e) => e.id == tx.id));
                  _saveState();
                  _showSnack('Deleted ${tx.payee}');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
