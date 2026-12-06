import 'package:flutter/material.dart';

class TransactionFilterBar extends StatelessWidget {
  final String selectedMonth;
  final List<String> availableMonths;
  final ValueChanged<String> onMonthChanged;

  final String selectedMode;
  final ValueChanged<String> onModeChanged;

  final String selectedType; // 'ALL' | 'debit' | 'credit'
  final ValueChanged<String> onTypeChanged;

  final String selectedEventHead;
  final List<String> availableEventHeads;
  final ValueChanged<String> onEventHeadChanged;

  final String sortBy; // 'date_desc' | 'date_asc' | 'amount_desc' | 'amount_asc'
  final ValueChanged<String> onSortChanged;

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearFilters;
  final bool hasActiveFilters;

  const TransactionFilterBar({
    super.key,
    required this.selectedMonth,
    required this.availableMonths,
    required this.onMonthChanged,
    required this.selectedMode,
    required this.onModeChanged,
    required this.selectedType,
    required this.onTypeChanged,
    required this.selectedEventHead,
    required this.availableEventHeads,
    required this.onEventHeadChanged,
    required this.sortBy,
    required this.onSortChanged,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearFilters,
    required this.hasActiveFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      color: Theme.of(context).cardColor,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search payee, category, SMS...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              searchController.clear();
                              onSearchChanged('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              if (hasActiveFilters) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.filter_alt_off, size: 16),
                  label: const Text('Clear', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                DropdownButton<String>(
                  value: selectedMonth,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  items: availableMonths.map((m) {
                    return DropdownMenuItem(value: m, child: Text(m));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) onMonthChanged(val);
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: selectedMode,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All Modes')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'CARD', child: Text('Card')),
                    DropdownMenuItem(value: 'NETBANKING', child: Text('NetBanking')),
                    DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  ],
                  onChanged: (val) {
                    if (val != null) onModeChanged(val);
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: selectedType,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All Types')),
                    DropdownMenuItem(value: 'debit', child: Text('Debits')),
                    DropdownMenuItem(value: 'credit', child: Text('Credits')),
                  ],
                  onChanged: (val) {
                    if (val != null) onTypeChanged(val);
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: selectedEventHead,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  items: availableEventHeads.map((e) {
                    return DropdownMenuItem(value: e, child: Text(e == 'ALL' ? 'All Events' : (e.isEmpty ? 'No Event' : e)));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) onEventHeadChanged(val);
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: sortBy,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  items: const [
                    DropdownMenuItem(value: 'date_desc', child: Text('Newest First')),
                    DropdownMenuItem(value: 'date_asc', child: Text('Oldest First')),
                    DropdownMenuItem(value: 'amount_desc', child: Text('Highest Amount')),
                    DropdownMenuItem(value: 'amount_asc', child: Text('Lowest Amount')),
                  ],
                  onChanged: (val) {
                    if (val != null) onSortChanged(val);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
