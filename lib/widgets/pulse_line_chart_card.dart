import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/pulse_analytics_models.dart';
import 'pulse_money_text.dart';

class PulseLineChartCard extends StatefulWidget {
  const PulseLineChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.model,
    required this.formatCurrency,
    required this.formatCompactAxis,
    this.onPointTap,
  });

  final String title;
  final String subtitle;
  final PulseLineChartModel model;
  final String Function(double amount) formatCurrency;
  final String Function(double value) formatCompactAxis;
  final ValueChanged<PulseLinePoint>? onPointTap;

  @override
  State<PulseLineChartCard> createState() => _PulseLineChartCardState();
}

class _PulseLineChartCardState extends State<PulseLineChartCard> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = widget.model.points;
    final activePoint = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < points.length)
        ? points[_selectedIndex!]
        : (points.isNotEmpty ? points.last : null);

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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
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
                    ],
                  ),
                ),
                if (activePoint != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          activePoint.fullDateLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                        PulseMoneyText(
                          widget.formatCurrency(activePoint.value),
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (widget.model.isEmpty || points.isEmpty)
              _EmptyChartBanner(
                title: widget.model.emptyTitle,
                subtitle: widget.model.emptySubtitle,
              )
            else
              SizedBox(
                height: 190,
                child: LineChart(
                  LineChartData(
                    minY: widget.model.minY,
                    maxY: widget.model.maxY,
                    minX: 0,
                    maxX: points.length <= 1
                        ? 1
                        : (points.length - 1).toDouble(),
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
                    lineTouchData: LineTouchData(
                      touchCallback: (event, response) {
                        final spot = response?.lineBarSpots?.firstOrNull;
                        if (spot != null) {
                          final idx = spot.x.round().clamp(0, points.length - 1);
                          setState(() => _selectedIndex = idx);
                          if (event is FlTapUpEvent) {
                            widget.onPointTap?.call(points[idx]);
                          }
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
                          interval: points.length > 6
                              ? (points.length / 5).ceilToDouble()
                              : 1,
                          getTitlesWidget: (value, meta) {
                            final idx = value.round();
                            if (idx < 0 || idx >= points.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                points[idx].label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: !widget.model.isSinglePoint,
                        color: theme.colorScheme.primary,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: widget.model.isSinglePoint ||
                              widget.model.isFlatSeries ||
                              points.length <= 8,
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.12),
                        ),
                        spots: points
                            .map((p) => FlSpot(p.index.toDouble(), p.value))
                            .toList(),
                      ),
                    ],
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
