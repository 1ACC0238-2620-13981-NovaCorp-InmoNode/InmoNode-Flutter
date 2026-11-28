import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inmonode/core/theme.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';

/// Projects real GeoJSON vertices to the available canvas without inventing lot geometry.
///
/// Every lot stays on the plan so the buyer keeps their bearings; while the filters are on, the lots that do not
/// meet them are greyed out and cannot be selected (US-16).
class LotMap extends StatelessWidget {
  final List<Lot> lots;

  /// The lots that meet the buyer's filters, or `null` when nothing is filtered.
  final Set<Lot>? matching;
  final ValueChanged<Lot> onSelected;
  const LotMap({
    super.key,
    required this.lots,
    this.matching,
    required this.onSelected,
  });

  // Style guide (Tabla 3.1): light green marks an available lot, terracotta a sold or blocked one.
  static const available = AppColors.lightGreen;
  static const unavailable = AppColors.terracotta;
  static const filteredOut = Color(0xFFEEEEEE);

  bool isMatching(Lot lot) => matching?.contains(lot) ?? true;

  /// The fill of [lot] on the plan.
  Color colorOf(Lot lot) {
    if (!isMatching(lot)) return filteredOut;
    return lot.isAvailable ? available : unavailable;
  }

  @override
  Widget build(BuildContext context) {
    final mapped = lots.where((lot) => lot.boundary.length >= 3).toList();
    if (mapped.isEmpty) {
      return const Text(
        'No hay geometría catastral para los lotes de este proyecto.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 280,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final painter = _LotPainter(mapped, colorOf, isMatching);
              return Semantics(
                label: 'Plano catastral. Selecciona también los lotes en la lista inferior.',
                child: GestureDetector(
                  onTapUp: (event) {
                    final size = Size(constraints.maxWidth, 280);
                    for (final entry in painter.paths(size).entries) {
                      if (isMatching(entry.key) &&
                          entry.value.contains(event.localPosition)) {
                        onSelected(entry.key);
                        break;
                      }
                    }
                  },
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, 280),
                    painter: painter,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            const _LegendEntry(color: available, label: 'Disponible'),
            const _LegendEntry(color: unavailable, label: 'No disponible'),
            if (matching != null)
              const _LegendEntry(color: filteredOut, label: 'Fuera del filtro'),
          ],
        ),
      ],
    );
  }
}

class _LegendEntry extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendEntry({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: Colors.black38),
        ),
        child: const SizedBox(width: 14, height: 14),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _LotPainter extends CustomPainter {
  final List<Lot> lots;
  final Color Function(Lot) colorOf;
  final bool Function(Lot) isMatching;
  _LotPainter(this.lots, this.colorOf, this.isMatching);

  Map<Lot, Path> paths(Size size) {
    final points = lots.expand((l) => l.boundary).toList();
    final minX = points.map((p) => p[0]).reduce(math.min);
    final maxX = points.map((p) => p[0]).reduce(math.max);
    final minY = points.map((p) => p[1]).reduce(math.min);
    final maxY = points.map((p) => p[1]).reduce(math.max);
    final factor = math.min(
      (size.width - 24) / math.max(maxX - minX, 0.00000001),
      (size.height - 24) / math.max(maxY - minY, 0.00000001),
    );
    return {
      for (final lot in lots)
        lot: Path()
          ..addPolygon([
            for (final p in lot.boundary)
              Offset(
                12 + (p[0] - minX) * factor,
                size.height - 12 - (p[1] - minY) * factor,
              ),
          ], true),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final entry in paths(size).entries) {
      canvas.drawPath(entry.value, Paint()..color = colorOf(entry.key));
      canvas.drawPath(
        entry.value,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = isMatching(entry.key) ? Colors.black87 : Colors.black26,
      );
    }
  }

  // Every rebuild brings a new painter whose colors come from the filters; repainting a few polygons is cheap.
  @override
  bool shouldRepaint(covariant _LotPainter oldDelegate) => true;
}
