import 'package:flutter/material.dart';
import 'package:inmonode/core/theme.dart';

/// The InmoNode isotype of the style guide (Project Report, Figura 3.1): a location pin over four cadastral lots
/// resting on two layers. Its geometry is the one of `ic_inmonode_logo` in InmoNode-Mobile, so both apps draw
/// the same mark.
///
/// The lots keep the brand greens; the pin and the layers take [ink], the theme's text color by default, so the
/// mark stays visible on a dark background.
class InmoNodeMark extends StatelessWidget {
  /// Height of the mark; its width keeps the 76:80 proportion of the isotype.
  final double size;
  final Color? ink;

  const InmoNodeMark({super.key, this.size = 48, this.ink});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size * InmoNodeMarkPainter.viewBox.width / InmoNodeMarkPainter.viewBox.height, size),
        painter: InmoNodeMarkPainter(ink: ink ?? Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

/// The InmoNode wordmark: "Inmo" in the text color and "Node" in forest green, as in the style guide.
class InmoNodeWordmark extends StatelessWidget {
  final double fontSize;
  final Color? ink;

  const InmoNodeWordmark({super.key, this.fontSize = 28, this.ink});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(
      fontFamily: AppFonts.josefinSans,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.1,
      color: ink ?? theme.colorScheme.onSurface,
    );
    final node = theme.brightness == Brightness.dark ? AppColors.lightGreen : AppColors.forestGreen;
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Inmo'),
          TextSpan(text: 'Node', style: TextStyle(color: node)),
        ],
      ),
      style: style,
      semanticsLabel: 'InmoNode',
    );
  }
}

/// The full brand lock-up: the isotype above the wordmark.
class InmoNodeLogo extends StatelessWidget {
  final double markSize;

  const InmoNodeLogo({super.key, this.markSize = 64});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InmoNodeMark(size: markSize),
        SizedBox(height: markSize / 8),
        InmoNodeWordmark(fontSize: markSize * 0.44),
      ],
    );
  }
}

/// Paints the isotype in its own 76 × 80 box, scaled to fit the canvas and centered in it.
class InmoNodeMarkPainter extends CustomPainter {
  /// The area of the original drawing (`ic_inmonode_logo`, translated by -12, -9) that the mark occupies.
  static const Rect viewBox = Rect.fromLTWH(12, 9, 76, 80);

  final Color ink;
  final Color lightLot;
  final Color darkLot;

  const InmoNodeMarkPainter({
    this.ink = AppColors.darkBlack,
    this.lightLot = AppColors.lightGreen,
    this.darkLot = AppColors.forestGreen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / viewBox.width) < (size.height / viewBox.height)
        ? size.width / viewBox.width
        : size.height / viewBox.height;
    canvas.save();
    canvas.translate((size.width - viewBox.width * scale) / 2, (size.height - viewBox.height * scale) / 2);
    canvas.scale(scale);
    canvas.translate(-viewBox.left, -viewBox.top);

    final light = Paint()..color = lightLot;
    final dark = Paint()..color = darkLot;
    canvas.drawPath(_lot(50, 36.3), light);
    canvas.drawPath(_lot(33, 44.8), light);
    canvas.drawPath(_lot(67, 44.8), dark);
    canvas.drawPath(_lot(50, 53.3), dark);

    final layer = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final top in [61.0, 68.5]) {
      canvas.drawPath(
        Path()
          ..moveTo(15, top)
          ..lineTo(50, top + 17.5)
          ..lineTo(85, top),
        layer,
      );
    }

    final pin = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(50, 38)
      ..cubicTo(46.5, 32.5, 41, 27.5, 41, 20)
      ..arcToPoint(const Offset(59, 20), radius: const Radius.circular(9), largeArc: true)
      ..cubicTo(59, 27.5, 53.5, 32.5, 50, 38)
      ..close()
      ..addOval(Rect.fromCircle(center: const Offset(50, 20), radius: 3.5));
    canvas.drawPath(pin, Paint()..color = ink);
    canvas.restore();
  }

  /// A lot of the isometric grid, given by its top vertex.
  static Path _lot(double x, double top) => Path()
    ..moveTo(x, top)
    ..lineTo(x + 14.5, top + 7.2)
    ..lineTo(x, top + 14.4)
    ..lineTo(x - 14.5, top + 7.2)
    ..close();

  @override
  bool shouldRepaint(InmoNodeMarkPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.lightLot != lightLot || oldDelegate.darkLot != darkLot;
}
