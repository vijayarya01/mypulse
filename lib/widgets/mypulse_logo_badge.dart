import 'package:flutter/material.dart';

class MyPulseLogoBadge extends StatelessWidget {
  const MyPulseLogoBadge({
    super.key,
    this.size = 36,
    this.showLabel = false,
  });

  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: Image.asset(
            'assets/images/mypulse_logo.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(size * 0.28),
              ),
              child: Icon(
                Icons.show_chart_rounded,
                size: size * 0.6,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 10),
          Text(
            'MyPulse',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ],
    );
  }
}
