import 'package:flutter/material.dart';
import 'pulse_money_text.dart';

class CalmItemRow extends StatelessWidget {
  const CalmItemRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.formattedAmount,
    this.trailingBadge,
    this.expandedDetail,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String formattedAmount;
  final Widget? trailingBadge;
  final Widget? expandedDetail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PulseMoneyText(
                        formattedAmount,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (trailingBadge != null) ...[
                        const SizedBox(height: 4),
                        trailingBadge!,
                      ],
                    ],
                  ),
                ],
              ),
              if (expandedDetail != null) ...[
                const SizedBox(height: 10),
                expandedDetail!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
