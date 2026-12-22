import 'widgets/privacy_data_view.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/pulse_analytics_models.dart';
import 'models/pulse_intent_filter.dart';
import 'models/tenant_profile.dart';
import 'services/pulse_analytics_engine.dart';
import 'services/pulse_seed_loader.dart';
import 'widgets/add_expense_sheet.dart';
import 'widgets/add_tenant_sheet.dart';
import 'widgets/calm_item_row.dart';
import 'widgets/mypulse_logo_badge.dart';
import 'widgets/pulse_filter_pills_bar.dart';
import 'widgets/pulse_line_chart_card.dart';
import 'widgets/pulse_pie_chart_card.dart';
import 'widgets/pulse_summary_data.dart';
import 'widgets/pulse_summary_header.dart';
import 'widgets/pulse_thumb_action_dock.dart';
import 'widgets/tenant_management_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyPulseApp());
}

class MyPulseApp extends StatelessWidget {
  const MyPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyPulse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D7377),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF14B8A6),
        brightness: Brightness.dark,
      ),
      home: const MyPulseHomeShell(),
    );
  }
}

class MyPulseHomeShell extends StatefulWidget {
  const MyPulseHomeShell({super.key});

  @override
  State<MyPulseHomeShell> createState() => _MyPulseHomeShellState();
}

class _MyPulseHomeShellState extends State<MyPulseHomeShell> {
  final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  final NumberFormat _compactInr = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  final DateFormat _shortDate = DateFormat('d MMM');

  int _selectedTab = 0;
  PulseIntentFilter _activeFilter = PulseIntentFilter.all;
  String? _highlightedCategory;
  Timer? _highlightTimer;

  final List<PulseExpenseRecord> _expenses = [];
  final List<TenantProfile> _tenants = [
    TenantProfile(
      id: 'ten_seed_1',
      fullName: 'Rohan Sharma',
      unitLabel: 'Sector 12 · Flat 204',
      countryCode: '+91',
      phone: '9812044110',
      email: 'rohan.sharma@example.com',
      monthlyRent: 16500,
      securityDeposit: 33000,
      leaseStart: DateTime(2026, 4, 1),
      leaseEnd: DateTime(2027, 3, 31),
      rentDueDay: 5,
      status: TenantPaymentStatus.dueSoon,
    ),
    TenantProfile(
      id: 'ten_seed_2',
      fullName: 'Priya Verma',
      unitLabel: 'Model Town · Floor 1',
      countryCode: '+91',
      phone: '9896055221',
      email: 'priya.verma@example.com',
      monthlyRent: 14000,
      securityDeposit: 28000,
      leaseStart: DateTime(2026, 1, 1),
      leaseEnd: DateTime(2026, 12, 31),
      rentDueDay: 1,
      status: TenantPaymentStatus.paid,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadSeedEntries();
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSeedEntries() async {
    try {
      final entries = await PulseSeedLoader.loadEntries();
      final mapped = entries
          .map(
            (e) => PulseExpenseRecord(
              id: e.id,
              title: e.title,
              amount: e.amount,
              date: DateTime.tryParse(e.date) ?? DateTime.now(),
              isCredit: e.isCredit || e.type == 'income',
              category: e.category,
              eventHead: e.eventHead,
            ),
          )
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      if (!mounted) return;
      setState(() {
        _expenses
          ..clear()
          ..addAll(mapped);
      });
    } catch (_) {
      // Keeps UI clean if seed asset is unavailable
    }
  }

  void _showTransientSnackBar(String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final controller = messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        showCloseIcon: true,
        closeIconColor: Theme.of(context).colorScheme.onInverseSurface,
        content: Text(message),
        action: action,
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      try {
        controller.close();
      } catch (_) {}
    });
  }

  void _highlightCategoryForTenSeconds(String category) {
    _highlightTimer?.cancel();
    setState(() => _highlightedCategory = category);
    _highlightTimer = Timer(const Duration(seconds: 12), () {
      if (mounted) {
        setState(() => _highlightedCategory = null);
      }
    });
  }

  List<PulseExpenseRecord> get _filteredExpenses {
    final now = DateTime.now();
    switch (_activeFilter) {
      case PulseIntentFilter.all:
        return _expenses;
      case PulseIntentFilter.thisWeek:
        final cutoff = now.subtract(const Duration(days: 7));
        return _expenses.where((e) => !e.date.isBefore(cutoff)).toList();
      case PulseIntentFilter.rentDue:
        return _expenses
            .where((e) => e.category.toLowerCase().contains('rent'))
            .toList();
      case PulseIntentFilter.income:
        return _expenses.where((e) => e.isCredit).toList();
      case PulseIntentFilter.unreviewedAlerts:
        return const [];
    }
  }


  String _buildFullExportCsv() {
    final buf = StringBuffer('record_type,date,type,title,amount,category,event_or_unit\n');
    for (final e in _expenses) {
      buf.writeln('transaction,${DateFormat('yyyy-MM-dd').format(e.date)},${e.isCredit ? 'income' : 'expense'},${e.title.replaceAll(',', ' ')},${e.amount.toStringAsFixed(2)},${e.category.replaceAll(',', ' ')},${(e.eventHead ?? '').replaceAll(',', ' ')}');
    }
    for (final t in _tenants) {
      buf.writeln('tenant,${DateFormat('yyyy-MM-dd').format(t.leaseStart)},${t.isActive ? 'active' : 'previous'},${t.fullName.replaceAll(',', ' ')},${t.monthlyRent.toStringAsFixed(2)},${t.status.label},${t.unitLabel.replaceAll(',', ' ')}');
    }
    return buf.toString();
  }

  String _buildPrintableSummaryText() {
    final buf = StringBuffer('MyPulse Financial & Tenant Summary\nGenerated: ${DateTime.now()}\n\n');
    buf.writeln('--- Transactions (${_expenses.length}) ---');
    for (final e in _expenses) {
      buf.writeln('${DateFormat('dd MMM yyyy').format(e.date)} | ${e.isCredit ? 'IN' : 'OUT'} | ${e.title} | ${_formatMoney(e.amount)} | ${e.category}');
    }
    buf.writeln('\n--- Tenants (${_tenants.length}) ---');
    for (final t in _tenants) {
      buf.writeln('${t.fullName} (${t.isActive ? 'Active' : 'Previous'}) | ${t.unitLabel} | ${_formatMoney(t.monthlyRent)}/mo | History: ${t.history.length}');
    }
    return buf.toString();
  }

  String _formatMoney(double value) => _inr.format(value);
  String _formatCompact(double value) => _compactInr.format(value);

  Future<void> _handleAddExpense() async {
    final draft = await showAddExpenseSheet(context);
    if (draft == null || !mounted) return;

    final record = PulseExpenseRecord(
      id: 'exp_${DateTime.now().millisecondsSinceEpoch}',
      title: draft.title,
      amount: draft.amount,
      date: draft.date,
      isCredit: draft.isCredit,
      category: draft.isCredit ? 'Income · ${draft.category.label}' : draft.category.label,
      eventHead: draft.eventHead,
    );

    setState(() {
      _expenses.insert(0, record);
    });

    final kind = record.isCredit ? 'Income' : 'Expense';
    _showTransientSnackBar(
      'Added $kind: ${record.title} (${_formatMoney(record.amount)})',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          if (!mounted) return;
          setState(() => _expenses.removeWhere((x) => x.id == record.id));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalOut = _expenses
        .where((e) => !e.isCredit)
        .fold<double>(0.0, (sum, e) => sum + e.amount);
    final totalIn = _expenses
        .where((e) => e.isCredit)
        .fold<double>(0.0, (sum, e) => sum + e.amount);
    final netCashflow = totalIn - totalOut;
    final rentCollected = _tenants
        .where((t) => t.status == TenantPaymentStatus.paid)
        .fold<double>(0.0, (s, t) => s + t.monthlyRent);

    final summaryData = PulseSummaryData(
      title: 'December 2026 so far',
      subtitle: 'Income ${_formatMoney(totalIn)} · Spent ${_formatMoney(totalOut)}',
      primaryLabel: 'Net Cashflow',
      primaryValue: netCashflow,
      metrics: [
        PulseSummaryMetric(
          label: 'Transactions',
          value: '${_expenses.length}',
        ),
        PulseSummaryMetric(
          label: 'Rent Collected',
          value: _formatMoney(rentCollected),
        ),
      ],
      actionLabel: 'Analytics',
      onActionTap: () => setState(() => _selectedTab = 1),
    );

    return Scaffold(
      appBar: AppBar(
        title: const MyPulseLogoBadge(size: 30, showLabel: true),
        centerTitle: false,
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _buildOverviewTab(summaryData),
          _buildAnalyticsTab(),
          TenantManagementView(
            tenants: _tenants,
            onAddTenant: (t) {
              setState(() => _tenants.insert(0, t));
              _showTransientSnackBar('Saved tenant: ${t.fullName}');
            },
            onMarkPaid: (t) {
              setState(() {
                final idx = _tenants.indexWhere((x) => x.id == t.id);
                if (idx != -1) {
                  _tenants[idx] = t.copyWith(status: TenantPaymentStatus.paid);
                }
              });
              _showTransientSnackBar('${t.fullName} marked as Paid');
            },
            onArchiveTenant: (t) {
              setState(() {
                final idx = _tenants.indexWhere((x) => x.id == t.id);
                if (idx != -1) {
                  _tenants[idx] = t.copyWith(isActive: false, movedOutDate: DateTime.now());
                }
              });
              _showTransientSnackBar('${t.fullName} moved to Previous Tenants');
            },
            onLogReminder: (t, entry) {
              setState(() {
                final idx = _tenants.indexWhere((x) => x.id == t.id);
                if (idx != -1) {
                  _tenants[idx] = t.copyWith(history: [entry, ...t.history]);
                }
              });
            },
            onDeleteTenant: (t) {
              setState(() => _tenants.removeWhere((x) => x.id == t.id));
              _showTransientSnackBar('Removed tenant: ${t.fullName}');
            },
          ),
          PrivacyDataView(
            buildFullExportCsv: _buildFullExportCsv,
            buildPrintableSummaryText: _buildPrintableSummaryText,
            onImportRows: (rows) {
              setState(() {
                for (final r in rows) {
                  _expenses.insert(
                    0,
                    PulseExpenseRecord(
                      id: 'csv_${DateTime.now().microsecondsSinceEpoch}_${r.title.hashCode}',
                      title: r.title,
                      amount: r.amount,
                      date: r.date,
                      isCredit: r.isCredit,
                      category: r.category,
                      eventHead: r.eventHead,
                    ),
                  );
                }
              });
              _showTransientSnackBar('Imported ${rows.length} transactions from CSV');
            },
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseThumbActionDock(
            primaryLabel: _selectedTab == 2 ? 'Add Tenant' : 'Add Expense',
            onPrimaryTap: () async {
              if (_selectedTab == 2) {
                final created = await showAddTenantSheet(context);
                if (created != null && mounted) {
                  setState(() => _tenants.insert(0, created));
                  _showTransientSnackBar('Saved tenant: ${created.fullName}');
                }
              } else {
                await _handleAddExpense();
              }
            },
          ),
          NavigationBar(
            selectedIndex: _selectedTab,
            onDestinationSelected: (i) => setState(() => _selectedTab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline_rounded),
                selectedIcon: Icon(Icons.pie_chart_rounded),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.apartment_outlined),
                selectedIcon: Icon(Icons.apartment_rounded),
                label: 'Tenants',
              ),
              NavigationDestination(
                icon: Icon(Icons.shield_outlined),
                selectedIcon: Icon(Icons.shield_rounded),
                label: 'Privacy & Data',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(PulseSummaryData summaryData) {
    final visible = _filteredExpenses;
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final counts = <PulseIntentFilter, int>{
      PulseIntentFilter.all: _expenses.length,
      PulseIntentFilter.thisWeek:
          _expenses.where((e) => !e.date.isBefore(cutoff)).length,
      PulseIntentFilter.rentDue: _expenses
          .where((e) => e.category.toLowerCase().contains('rent'))
          .length,
      PulseIntentFilter.income: _expenses.where((e) => e.isCredit).length,
      PulseIntentFilter.unreviewedAlerts: 0,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        PulseSummaryHeader(data: summaryData),
        const SizedBox(height: 14),
        PulseFilterPillsBar(
          selected: _activeFilter,
          counts: counts,
          onSelected: (f) => setState(() => _activeFilter = f),
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.filter_list_off_rounded, size: 36),
                  const SizedBox(height: 8),
                  Text('No entries match "${_activeFilter.label}"'),
                ],
              ),
            ),
          )
        else
          ...visible.map(
            (e) => CalmItemRow(
              title: e.title,
              subtitle:
                  '${e.isCredit ? "Income" : "Expense"} · ${e.category} · ${_shortDate.format(e.date)}',
              formattedAmount:
                  '${e.isCredit ? '+' : '-'}${_formatMoney(e.amount)}',
            ),
          ),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    final grouped = <String, ({double amount, int count, PulseDrillDownTarget? target})>{};
    for (final e in _expenses.where((x) => !x.isCredit)) {
      final prev = grouped[e.category];
      grouped[e.category] = (
        amount: (prev?.amount ?? 0.0) + e.amount,
        count: (prev?.count ?? 0) + 1,
        target: null,
      );
    }

    final pieModel = PulseAnalyticsEngine.buildPieModel(groupedTotals: grouped);
    final sortedForTrend = [..._expenses]..sort((a, b) => a.date.compareTo(b.date));
    final lineModel = PulseAnalyticsEngine.buildLineModel(
      rawPoints: [
        for (var i = 0; i < sortedForTrend.length; i++)
          PulseLinePoint(
            index: i,
            label: _shortDate.format(sortedForTrend[i].date),
            fullDateLabel:
                '${_shortDate.format(sortedForTrend[i].date)} · ${sortedForTrend[i].title}',
            value: sortedForTrend[i].amount,
            cumulativeValue: 0,
            itemCount: 1,
          ),
      ],
    );

    final highlightedItems = _highlightedCategory == null
        ? const <PulseExpenseRecord>[]
        : _expenses
            .where((e) => !e.isCredit && e.category == _highlightedCategory)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        PulsePieChartCard(
          title: 'Spending by Category',
          subtitle: 'Click or hover a category below to inspect expenses (stays 12s)',
          model: pieModel,
          formatCurrency: _formatMoney,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: grouped.keys.map((cat) {
            final isSelected = _highlightedCategory == cat;
            return MouseRegion(
              onEnter: (_) => _highlightCategoryForTenSeconds(cat),
              child: ActionChip(
                avatar: Icon(
                  isSelected ? Icons.visibility_rounded : Icons.touch_app_outlined,
                  size: 16,
                ),
                label: Text('$cat (${grouped[cat]!.count})'),
                onPressed: () => _highlightCategoryForTenSeconds(cat),
              ),
            );
          }).toList(),
        ),
        if (_highlightedCategory != null) ...[
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$_highlightedCategory · ${highlightedItems.length} expenses',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss',
                        onPressed: () {
                          _highlightTimer?.cancel();
                          setState(() => _highlightedCategory = null);
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  ...highlightedItems.take(8).map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.title} · ${_shortDate.format(item.date)}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                _formatMoney(item.amount),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        PulseLineChartCard(
          title: 'Cashflow Trend',
          subtitle: 'Chronological view formatted by date (e.g., 5 Dec, 22 Dec)',
          model: lineModel,
          formatCurrency: _formatMoney,
          formatCompactAxis: _formatCompact,
        ),
      ],
    );
  }
}
