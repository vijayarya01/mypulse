import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/pulse_analytics_models.dart';
import 'pulse_money_text.dart';

class PulsePieChartCard extends StatefulWidget {
  const PulsePieChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.model,
    required this.formatCurrency,
    this.onSliceTap,
  });

  final String title;
  final String subtitle;
  final PulsePieChartModel model;
  final String Function(double amount) formatCurrency;
  final ValueChanged<PulseChartSlice>? onSliceTap;

  @override
  State<PulsePieChartCard> createState() => _PulsePieChartCardState();
}

class _PulsePieChartCardState extends State<PulsePieChartCard> {
  int _touchedIndex = -1;

  static const List<Color> _palette = [
    Color(0xFF0F4C81),
    Color(0xFF0D9488),
    Color(0xFFD97706),
    Color(0xFF16A34A),
    Color(0xFF7C3AED),
    Color(0xFF64748B),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              widget.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (widget.model.isEmpty || widget.model.slices.isEmpty)
              _EmptyChartBanner(
                title: widget.model.emptyTitle,
                subtitle: widget.model.emptySubtitle,
              )
            else
              _buildChartAndLegend(context),
          ],
        ),
      ),
    );
  }

  Widget _buildChartAndLegend(BuildContext context) {
    final theme = Theme.of(context);
    final slices = widget.model.slices;
    final selectedSlice =
        (_touchedIndex >= 0 && _touchedIndex < slices.length)
            ? slices[_touchedIndex]
            : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 460;

        final chartWidget = SizedBox(
          width: 156,
          height: 156,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 46,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      final idx =
                          response?.touchedSection?.touchedSectionIndex ?? -1;
                      setState(() {
                        _touchedIndex = idx;
                      });
                      if (event is FlTapUpEvent &&
                          idx >= 0 &&
                          idx < slices.length) {
                        widget.onSliceTap?.call(slices[idx]);
                      }
                    },
                  ),
                  sections: List.generate(slices.length, (i) {
                    final s = slices[i];
                    final isTouched = i == _touchedIndex;
                    final color = _palette[i % _palette.length];
                    return PieChartSectionData(
                      value: s.amount <= 0 ? 0.0001 : s.amount,
                      color: color,
                      radius: isTouched ? 26 : 21,
                      showTitle: false,
                    );
                  }),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PulseMoneyText(
                    widget.formatCurrency(
                      selectedSlice?.amount ?? widget.model.totalAmount,
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    selectedSlice?.label ?? 'Total',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final legendWidget = Column(
          children: List.generate(slices.length, (i) {
            final s = slices[i];
            final color = _palette[i % _palette.length];
            final isSelected = i == _touchedIndex;
            return InkWell(
              onTap: () {
                setState(() => _touchedIndex = isSelected ? -1 : i);
                widget.onSliceTap?.call(s);
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.surfaceContainerHighest
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PulseMoneyText(
                      widget.formatCurrency(s.amount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${s.sharePercent.toStringAsFixed(1)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        );

        if (isNarrow) {
          return Column(
            children: [
              chartWidget,
              const SizedBox(height: 14),
              legendWidget,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            chartWidget,
            const SizedBox(width: 16),
            Expanded(child: legendWidget),
          ],
        );
      },
    );
  }
}

class _EmptyChartBanner extends StatelessWidget {
  const _EmptyChartBanner({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
