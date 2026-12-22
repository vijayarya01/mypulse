import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/pulse_analytics_models.dart';

class PulseBarChartCard extends StatefulWidget {
  const PulseBarChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.model,
    required this.formatCompactAxis,
    this.primaryLegendLabel = 'Primary',
    this.secondaryLegendLabel,
    this.onBarTap,
  });

  final String title;
  final String subtitle;
  final PulseBarChartModel model;
  final String Function(double value) formatCompactAxis;
  final String primaryLegendLabel;
  final String? secondaryLegendLabel;
  final ValueChanged<PulseBarItem>? onBarTap;

  @override
  State<PulseBarChartCard> createState() => _PulseBarChartCardState();
}

class _PulseBarChartCardState extends State<PulseBarChartCard> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bars = widget.model.bars;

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
            if (widget.model.isEmpty || bars.isEmpty)
              _EmptyChartBanner(
                title: widget.model.emptyTitle,
                subtitle: widget.model.emptySubtitle,
              )
            else
              SizedBox(
                height: 195,
                child: BarChart(
                  BarChartData(
                    minY: widget.model.minY,
                    maxY: widget.model.maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.45),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      touchCallback: (event, response) {
                        final idx =
                            response?.spot?.touchedBarGroupIndex ?? -1;
                        setState(() => _touchedIndex = idx);
                        if (event is FlTapUpEvent &&
                            idx >= 0 &&
                            idx < bars.length) {
                          widget.onBarTap?.call(bars[idx]);
                        }
                      },
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.min || value == meta.max) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              widget.formatCompactAxis(value),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= bars.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                bars[idx].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: idx == _touchedIndex
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontWeight: idx == _touchedIndex
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(bars.length, (i) {
                      final b = bars[i];
                      final rods = <BarChartRodData>[
                        BarChartRodData(
                          toY: b.primaryValue,
                          width: widget.secondaryLegendLabel != null ? 14 : 20,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          color: theme.colorScheme.primary,
                        ),
                        if (widget.secondaryLegendLabel != null)
                          BarChartRodData(
                            toY: b.secondaryValue,
                            width: 14,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            color: theme.colorScheme.secondary,
                          ),
                      ];

                      return BarChartGroupData(
                        x: i,
                        barsSpace: 6,
                        barRods: rods,
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChartBanner extends StatelessWidget {
  const _EmptyChartBanner({required this.title, required this.subtitle});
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
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
