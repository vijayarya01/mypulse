import 'package:flutter/material.dart';

import 'copy/pulse_copy.dart';
import 'models/pulse_analytics_models.dart';
import 'models/pulse_intent_filter.dart';
import 'models/rent_urgency_group.dart';
import 'navigation/pulse_drill_down_router.dart';
import 'services/pulse_analytics_engine.dart';
import 'state/pulse_analytics_controller.dart';
import 'state/pulse_undo_controller.dart';
import 'widgets/calm_item_row.dart';
import 'widgets/pulse_bar_chart_card.dart';
import 'widgets/pulse_destructive_actions.dart';
import 'widgets/pulse_feedback.dart';
import 'widgets/pulse_filter_pills_bar.dart';
import 'widgets/pulse_line_chart_card.dart';
import 'widgets/pulse_pie_chart_card.dart';
import 'widgets/pulse_summary_data.dart';
import 'widgets/pulse_summary_header.dart';
import 'widgets/pulse_thumb_action_dock.dart';
import 'widgets/pulse_viewport_guard.dart';
import 'widgets/urgency_rent_reminders_list.dart';

void main() {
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
        colorSchemeSeed: const Color(0xFF0E1D32),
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
  final PulseAnalyticsController _analyticsController =
      PulseAnalyticsController();
  final PulseUndoController _undoController = PulseUndoController();

  int _selectedTab = 0;
  PulseIntentFilter _activeFilter = PulseIntentFilter.all;

  final List<RentReminderSummary> _rentItems = [
    const RentReminderSummary(
      id: 'r1',
      tenantLabel: 'Rahul Sharma · Apt 4B',
      dueDateLabel: 'Due Dec 25 (In 3 days)',
      amount: 14500,
      daysUntilDue: 3,
      isPaid: false,
    ),
    const RentReminderSummary(
      id: 'r2',
      tenantLabel: 'Priya Patel · Flat 201',
      dueDateLabel: 'Paid for December',
      amount: 18000,
      daysUntilDue: 12,
      isPaid: true,
    ),
  ];

  final List<PulseExpenseRecord> _expenses = [
    PulseExpenseRecord(
      id: 'e1',
      title: 'UHBVN Electricity',
      amount: 3420,
      date: DateTime(2026, 12, 8),
      isCredit: false,
      category: 'Utilities',
    ),
    PulseExpenseRecord(
      id: 'e2',
      title: 'HDFC Fuel Stn',
      amount: 1200,
      date: DateTime(2026, 12, 10),
      isCredit: false,
      category: 'Transport',
    ),
  ];

  @override
  void dispose() {
    _analyticsController.dispose();
    _undoController.dispose();
    super.dispose();
  }

  String _formatINR(double amount) {
    final rounded = amount.round();
    final str = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
      buf.write(str[i]);
    }
    return '${rounded < 0 ? '-' : ''}INR $buf';
  }

  String _formatCompactAxis(double value) {
    if (value.abs() >= 100000) {
      return 'INR ${(value / 100000).toStringAsFixed(1)}L';
    }
    if (value.abs() >= 1000) {
      return 'INR ${(value / 1000).toStringAsFixed(0)}K';
    }
    return 'INR ${value.toStringAsFixed(0)}';
  }

  void _handleDrillDown(PulseDrillDownTarget? target) {
    dispatchPulseDrillDown(
      target,
      PulseDrillDownCallbacks(
        onOpenLedgerDebits: () {
          setState(() {
            _selectedTab = 0;
            _activeFilter = PulseIntentFilter.thisWeek;
          });
        },
        onOpenLedgerCredits: () {
          setState(() {
            _selectedTab = 0;
            _activeFilter = PulseIntentFilter.income;
          });
        },
        onOpenCategory: (category) {
          setState(() => _selectedTab = 0);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Filtered ledger by $category')),
          );
        },
        onOpenEventTag: (eventTag) {
          setState(() => _selectedTab = 1);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Focused analytics on #$eventTag')),
          );
        },
        onOpenBillsReminders: () => setState(() => _selectedTab = 0),
        onOpenTenantRent: () => setState(() => _selectedTab = 2),
      ),
    );
  }

  void _markRentPaidWithUndo(RentReminderSummary item) {
    final index = _rentItems.indexWhere((r) => r.id == item.id);
    if (index == -1) return;
    final previous = _rentItems[index];

    setState(() {
      _rentItems[index] = RentReminderSummary(
        id: previous.id,
        tenantLabel: previous.tenantLabel,
        dueDateLabel: 'Paid for December',
        amount: previous.amount,
        daysUntilDue: previous.daysUntilDue,
        isPaid: true,
      );
    });

    _undoController.recordAndPrompt(
      context,
      id: 'rent_${previous.id}',
      message: PulseCopy.paidForMonth('December'),
      restore: () {
        if (!mounted) return;
        setState(() => _rentItems[index] = previous);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dueRentCount = _rentItems.where((r) => !r.isPaid).length;
    final totalSpend = _expenses
        .where((e) => !e.isCredit)
        .fold<double>(0, (sum, e) => sum + e.amount);

    final summaryData = PulseSummaryData(
      periodLabel: 'December 2026 so far',
      formattedAmount: _formatINR(totalSpend),
      contextSubtitle: 'Confirmed expenses · iOS & Android sync ready',
      statusBadgeText: PulseCopy.rentDueSoon(dueRentCount),
      statusTone: dueRentCount > 0
          ? PulseStatusTone.urgent
          : PulseStatusTone.calm,
      actionLabel: 'Open Analytics Hub',
      onActionTap: () => setState(() => _selectedTab = 1),
    );

    final filterCounts = <PulseIntentFilter, int>{
      PulseIntentFilter.all: _expenses.length + _rentItems.length,
      PulseIntentFilter.unreviewedAlerts: 0,
      PulseIntentFilter.thisWeek: _expenses.length,
      PulseIntentFilter.rentDue: dueRentCount,
      PulseIntentFilter.income: _expenses.where((e) => e.isCredit).length,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _buildOverviewTab(summaryData, filterCounts),
            _buildAnalyticsHubTab(),
            _buildRentTab(),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseThumbActionDock(
            primaryLabel: PulseCopy.addExpense,
            onPrimaryTap: () {},
            secondaryLabel: PulseCopy.addTenant,
            onSecondaryTap: () {},
          ),
          NavigationBar(
            selectedIndex: _selectedTab,
            onDestinationSelected: (i) => setState(() => _selectedTab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.apartment_outlined),
                selectedIcon: Icon(Icons.apartment_rounded),
                label: 'Rent',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    PulseSummaryData summaryData,
    Map<PulseIntentFilter, int> filterCounts,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        PulseSummaryHeader(
          data: summaryData,
          applyTopSafeArea: false,
        ),
        const SizedBox(height: 12),
        PulseFilterPillsBar(
          selected: _activeFilter,
          counts: filterCounts,
          onSelected: (filter) => setState(() => _activeFilter = filter),
        ),
        const SizedBox(height: 14),
        if (_expenses.isEmpty)
          PulseEmptyStateCard(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses recorded yet',
            description:
                'Add a manual expense or confirm a parsed alert to populate your charts.',
            actionLabel: PulseCopy.addExpense,
            onAction: () {},
          )
        else
          ..._expenses.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                elevation: 0,
                child: Row(
                  children: [
                    Expanded(
                      child: CalmItemRow(
                        title: e.title,
                        subtitle: '${e.category} · ${PulseCopy.parsedFromAlert}',
                        formattedAmount: _formatINR(e.amount),
                      ),
                    ),
                    PulseOverflowMenuButton(
                      onInspect: () {},
                      onDelete: () async {
                        final ok = await confirmDestructiveAction(
                          context,
                          title: 'Remove entry?',
                          message: 'Remove ${e.title} (${_formatINR(e.amount)})?',
                          confirmLabel: 'Remove',
                        );
                        if (!ok) return;
                        final idx = _expenses.indexOf(e);
                        if (idx == -1) return;
                        setState(() => _expenses.removeAt(idx));
                        _undoController.recordAndPrompt(
                          context,
                          id: 'exp_${e.id}',
                          message: PulseCopy.deletedEntry,
                          restore: () {
                            if (!mounted) return;
                            setState(() => _expenses.insert(idx, e));
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAnalyticsHubTab() {
    return AnimatedBuilder(
      animation: _analyticsController,
      builder: (context, _) {
        final grouped = <String,
            ({double amount, int count, PulseDrillDownTarget? target})>{};
        for (final e in _expenses.where((x) => !x.isCredit)) {
          final current = grouped[e.category];
          grouped[e.category] = (
            amount: (current?.amount ?? 0) + e.amount,
            count: (current?.count ?? 0) + 1,
            target: PulseDrillDownTarget(
              module: PulseDrillDownModule.categoryTag,
              filterKey: e.category,
              label: e.category,
            ),
          );
        }

        final pieModel = PulseAnalyticsEngine.buildPieModel(
          groupedTotals: grouped,
          excludeOther: _analyticsController.excludeOutliers,
        );

        final linePoints = <PulseLinePoint>[
          for (var i = 0; i < _expenses.length; i++)
            PulseLinePoint(
              index: i,
              label: 'D${_expenses[i].date.day}',
              fullDateLabel:
                  'Dec ${_expenses[i].date.day} · ${_expenses[i].title}',
              value: _expenses[i].amount,
              cumulativeValue: 0,
              itemCount: 1,
              drillDown: const PulseDrillDownTarget(
                module: PulseDrillDownModule.ledgerDebits,
              ),
            ),
        ];
        final lineModel = PulseAnalyticsEngine.buildLineModel(
          rawPoints: linePoints,
        );

        final barItems = <PulseBarItem>[
          for (final entry in grouped.entries)
            PulseBarItem(
              id: entry.key,
              label: entry.key,
              primaryValue: entry.value.amount,
              secondaryValue: 0,
              itemCount: entry.value.count,
              drillDown: entry.value.target,
            ),
        ];
        final barModel = PulseAnalyticsEngine.buildBarModel(items: barItems);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Analytics Hub',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                FilterChip(
                  selected: _analyticsController.excludeOutliers,
                  label: const Text('Trim top outlier'),
                  onSelected: (_) => _analyticsController.toggleExcludeOutliers(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PulseResponsiveSection(
              children: [
                PulsePieChartCard(
                  title: 'Expense share',
                  subtitle: 'Tap a slice to inspect or drill down',
                  model: pieModel,
                  formatCurrency: _formatINR,
                  onSliceTap: (slice) => _handleDrillDown(slice.drillDown),
                ),
                PulseLineChartCard(
                  title: 'Spend trajectory',
                  subtitle: 'Tap a point to view date total',
                  model: lineModel,
                  formatCurrency: _formatINR,
                  formatCompactAxis: _formatCompactAxis,
                  onPointTap: (point) => _handleDrillDown(point.drillDown),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PulseBarChartCard(
              title: 'Category comparison',
              subtitle: 'Tap a bar to open matching transactions',
              model: barModel,
              formatCompactAxis: _formatCompactAxis,
              onBarTap: (bar) => _handleDrillDown(bar.drillDown),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRentTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        UrgencyRentRemindersList(
          items: _rentItems,
          formatCurrency: _formatINR,
          onItemTap: _markRentPaidWithUndo,
        ),
      ],
    );
  }
}
