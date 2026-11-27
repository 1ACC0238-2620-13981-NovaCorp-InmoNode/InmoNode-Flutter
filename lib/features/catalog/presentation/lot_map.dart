import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';

/// Projects real GeoJSON vertices to the available canvas without inventing lot geometry.
class LotMap extends StatelessWidget {
  final List<Lot> lots;
  final ValueChanged<Lot> onSelected;
  const LotMap({super.key, required this.lots, required this.onSelected});
  @override
  Widget build(BuildContext context) {
    final mapped = lots.where((lot) => lot.boundary.length >= 3).toList();
    if (mapped.isEmpty) {
      return const Text('No hay geometría catastral para los lotes filtrados.');
    }
    return SizedBox(
      height: 280,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = _LotPainter(mapped);
          return Semantics(
            label: 'Plano catastral. Selecciona también los lotes en la lista inferior.',
            child: GestureDetector(
              onTapUp: (event) {
                for (final entry
                    in painter.paths(Size(constraints.maxWidth, 280)).entries) {
                  if (entry.value.contains(event.localPosition)) {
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
    );
  }
}

class _LotPainter extends CustomPainter {
  final List<Lot> lots;
  _LotPainter(this.lots);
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
      canvas.drawPath(
        entry.value,
        Paint()
          ..color = entry.key.isAvailable
              ? Colors.green.shade300
              : Colors.grey.shade400,
      );
      canvas.drawPath(
        entry.value,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.black87,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LotPainter oldDelegate) =>
      oldDelegate.lots != lots;
}
