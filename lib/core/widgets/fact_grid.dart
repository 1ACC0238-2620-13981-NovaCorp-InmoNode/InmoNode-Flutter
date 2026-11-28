import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Labelled figures (a rate, a price, a term) in tiles that share the width: two per row on a phone and more
/// as the window widens, so a phone does not show a single narrow column with the right half empty.
class FactGrid extends StatelessWidget {
  static const double minTileWidth = 200;
  static const double spacing = 12;

  /// Each fact as its label and its value.
  final List<(String, String)> facts;

  const FactGrid({super.key, required this.facts});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = math.max(2, ((constraints.maxWidth + spacing) / (minTileWidth + spacing)).floor());
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: width,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(value, style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
