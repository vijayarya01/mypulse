import 'package:flutter/material.dart';

class PulseViewportTokens {
  const PulseViewportTokens._();

  static const double compactMaxWidth = 680;
  static const double minTouchTarget = 44;
  static const double recommendedTouchTarget = 48;

  static bool isWideViewport(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= compactMaxWidth;

  static Duration animationDuration(
    BuildContext context, {
    Duration normal = const Duration(milliseconds: 220),
  }) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return disableAnimations ? Duration.zero : normal;
  }

  static TextScaler clampedTextScaler(
    BuildContext context, {
    double maxScale = 1.35,
  }) {
    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    return TextScaler.linear(scale.clamp(1.0, maxScale));
  }
}

class PulseResponsiveSection extends StatelessWidget {
  const PulseResponsiveSection({
    super.key,
    required this.children,
    this.spacing = 14,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final isWide = PulseViewportTokens.isWideViewport(context);
    if (!isWide || children.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) SizedBox(height: spacing),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      final first = children[i];
      final second = i + 1 < children.length ? children[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: spacing),
            Expanded(child: second ?? const SizedBox.shrink()),
          ],
        ),
      );
      if (i + 2 < children.length) {
        rows.add(SizedBox(height: spacing));
      }
    }
    return Column(children: rows);
  }
}
