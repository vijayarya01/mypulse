import 'package:flutter/material.dart';
import 'pulse_summary_data.dart';

class PulseSummaryHeader extends StatelessWidget {
  const PulseSummaryHeader({
    super.key,
    required this.data,
    this.applyTopSafeArea = false,
    this.maxTextScaleFactor = 1.35,
  });

  final PulseSummaryData data;
  final bool applyTopSafeArea;
  final double maxTextScaleFactor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final isDarkSurface = theme.brightness == Brightness.dark;

    final topInset = applyTopSafeArea ? mediaQuery.padding.top : 0.0;
    final horizontalInset = mediaQuery.padding.left > mediaQuery.padding.right
        ? mediaQuery.padding.left
        : mediaQuery.padding.right;

    final currentScale = mediaQuery.textScaler.scale(1.0);
    final effectiveScaler = TextScaler.linear(
      currentScale.clamp(1.0, maxTextScaleFactor),
    );

    final cardColor = isDarkSurface
        ? const Color(0xFF132238)
        : const Color(0xFF0E1D32);
    const primaryTextColor = Colors.white;
    const secondaryTextColor = Color(0xFFB8C6D8);
    final actionFillColor = Colors.white.withValues(alpha: 0.06);
    final actionBorderColor = Colors.white.withValues(alpha: 0.14);

    final (pillBg, pillDot, pillText) = _resolveBadgeColors(data.statusTone);

    final cardContent = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  data.periodLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                label: 'Status: ${data.statusBadgeText}',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: pillDot,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            data.statusBadgeText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: pillText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Primary spend amount ${data.formattedAmount}',
            child: Text(
              data.formattedAmount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: primaryTextColor,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.contextSubtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: secondaryTextColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (data.actionLabel != null && data.onActionTap != null) ...[
            const SizedBox(height: 14),
            Semantics(
              button: true,
              label: data.actionLabel!,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Material(
                  color: actionFillColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: actionBorderColor),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: data.onActionTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${data.actionLabel!} ->',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: primaryTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: secondaryTextColor,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: effectiveScaler),
      child: Padding(
        padding: EdgeInsets.only(
          top: topInset,
          left: horizontalInset,
          right: horizontalInset,
        ),
        child: cardContent,
      ),
    );
  }

  (Color, Color, Color) _resolveBadgeColors(PulseStatusTone tone) {
    switch (tone) {
      case PulseStatusTone.urgent:
        return (
          const Color(0xFF3A2A14),
          const Color(0xFFF59E0B),
          const Color(0xFFFBBF24),
        );
      case PulseStatusTone.action:
        return (
          const Color(0xFF142E3C),
          const Color(0xFF38BDF8),
          const Color(0xFF7DD3FC),
        );
      case PulseStatusTone.calm:
        return (
          const Color(0xFF143329),
          const Color(0xFF34D399),
          const Color(0xFF6EE7B7),
        );
    }
  }
}
