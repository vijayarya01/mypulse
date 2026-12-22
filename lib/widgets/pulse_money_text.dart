import 'package:flutter/material.dart';

class PulseMoneyText extends StatelessWidget {
  const PulseMoneyText(
    this.amountText, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.semanticsLabel,
  });

  final String amountText;
  final TextStyle? style;
  final int maxLines;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.titleMedium;
    final tabularStyle = baseStyle?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Semantics(
      label: semanticsLabel ?? 'Amount $amountText',
      child: Text(
        amountText,
        maxLines: maxLines,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: tabularStyle,
      ),
    );
  }
}
