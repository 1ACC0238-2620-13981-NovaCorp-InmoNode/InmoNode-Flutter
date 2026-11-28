import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';

/// A circular chart of the share already paid (US-23), with the percentage in its middle.
class PaymentProgressRing extends StatelessWidget {
  /// From 0 to 100, as the Web Services send it.
  final num percentage;
  final double size;
  const PaymentProgressRing({
    super.key,
    required this.percentage,
    this.size = 128,
  });

  /// The share of the circle that is filled.
  double get fraction => (percentage / 100).clamp(0, 1).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = BuyerLabels.percent(percentage);
    return Semantics(
      label: 'Avance de pago: $label',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            fraction: fraction,
            paid: theme.colorScheme.primary,
            owed: theme.colorScheme.surfaceContainerHighest,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style:
                      (size < 100
                              ? theme.textTheme.labelLarge
                              : theme.textTheme.titleLarge)
                          ?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (size >= 100)
                  Text('pagado', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;
  final Color paid;
  final Color owed;
  _RingPainter({
    required this.fraction,
    required this.paid,
    required this.owed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.14;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = owed;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);
    if (fraction > 0) {
      // From the top, clockwise, as a clock fills.
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * fraction,
        false,
        paint..color = paid,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.paid != paid ||
      oldDelegate.owed != owed;
}

/// Marks an account statement whose installments are all paid (US-23, Scenario 2). The lot stays SOLD in the
/// catalog: being settled belongs to the statement, not to the inventory.
class SettledLabel extends StatelessWidget {
  const SettledLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          'Liquidado',
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: colors.onPrimaryContainer),
        ),
      ),
    );
  }
}
