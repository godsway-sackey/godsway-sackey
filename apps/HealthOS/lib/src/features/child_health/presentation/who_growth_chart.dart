import 'package:flutter/material.dart';
import '../../../theme/gs_spacing.dart';
import '../domain/who_growth_reference.dart';

class WhoGrowthChart extends StatelessWidget {
  final String sex;
  final WhoGrowthReference reference;
  final double measurementCm;
  final double weightKg;

  const WhoGrowthChart({
    super.key,
    required this.sex,
    required this.reference,
    required this.measurementCm,
    required this.weightKg,
  });

  @override
  Widget build(BuildContext context) {
    final points = WhoGrowthCalculator.chartPoints(
      sex: sex,
      reference: reference,
    );
    final measureLabel = reference == WhoGrowthReference.weightForLength
        ? 'Length (cm)'
        : 'Height (cm)';
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${sex.toLowerCase().startsWith('f') ? 'Girls' : 'Boys'} • ${reference.code}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Red: -3 SD • Amber: -2 SD • Green: median • blue: +2/+3 SD',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: GSSpacing.sm),
          SizedBox(
            height: 240,
            width: double.infinity,
            child: CustomPaint(
              painter: WhoGrowthChartPainter(
                points: points,
                measurementCm: measurementCm,
                weightKg: weightKg,
                xLabel: measureLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WhoGrowthChartPainter extends CustomPainter {
  final List<WhoGrowthChartPoint> points;
  final double measurementCm;
  final double weightKg;
  final String xLabel;

  const WhoGrowthChartPainter({
    required this.points,
    required this.measurementCm,
    required this.weightKg,
    required this.xLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 38.0;
    const top = 12.0;
    const right = 12.0;
    const bottom = 30.0;
    final chart = Rect.fromLTWH(
      left,
      top,
      size.width - left - right,
      size.height - top - bottom,
    );
    final xMin = points.first.lengthOrHeightCm;
    final xMax = points.last.lengthOrHeightCm;
    final yMin = points.map((p) => p.minus3).reduce((a, b) => a < b ? a : b);
    final yMax = points.map((p) => p.plus3).reduce((a, b) => a > b ? a : b);
    final plottedYMin = yMin < weightKg ? yMin : weightKg;
    final plottedYMax = yMax > weightKg ? yMax : weightKg;
    final yPadding = (plottedYMax - plottedYMin) * 0.08;
    final safeYMin = plottedYMin - yPadding;
    final safeYMax = plottedYMax + yPadding;
    double x(double value) =>
        chart.left + (value - xMin) / (xMax - xMin) * chart.width;
    double y(double value) =>
        chart.bottom -
        (value - safeYMin) / (safeYMax - safeYMin) * chart.height;

    final axis = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(chart.left, chart.top),
      Offset(chart.left, chart.bottom),
      axis,
    );
    canvas.drawLine(
      Offset(chart.left, chart.bottom),
      Offset(chart.right, chart.bottom),
      axis,
    );

    final curves = <(List<double>, Color)>[
      (points.map((p) => p.minus3).toList(), const Color(0xFFDC2626)),
      (points.map((p) => p.minus2).toList(), const Color(0xFFF59E0B)),
      (points.map((p) => p.median).toList(), const Color(0xFF16A34A)),
      (points.map((p) => p.plus2).toList(), const Color(0xFF2563EB)),
      (points.map((p) => p.plus3).toList(), const Color(0xFF2563EB)),
    ];
    for (final curve in curves) {
      final path = Path();
      for (var index = 0; index < points.length; index++) {
        final offset = Offset(
          x(points[index].lengthOrHeightCm),
          y(curve.$1[index]),
        );
        if (index == 0) {
          path.moveTo(offset.dx, offset.dy);
        } else {
          path.lineTo(offset.dx, offset.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = curve.$2
          ..style = PaintingStyle.stroke
          ..strokeWidth = curve.$2 == const Color(0xFF16A34A) ? 2 : 1.25,
      );
    }

    if (measurementCm >= xMin && measurementCm <= xMax) {
      final point = Offset(x(measurementCm), y(weightKg));
      canvas.drawCircle(point, 6, Paint()..color = const Color(0xFF111827));
      canvas.drawCircle(point, 3, Paint()..color = Colors.white);
    }
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    textPainter.text = TextSpan(
      text: xLabel,
      style: const TextStyle(fontSize: 10, color: Color(0xFF475569)),
    );
    textPainter.layout(maxWidth: chart.width);
    textPainter.paint(
      canvas,
      Offset(chart.center.dx - textPainter.width / 2, size.height - 18),
    );
    textPainter.text = const TextSpan(
      text: 'kg',
      style: TextStyle(fontSize: 10, color: Color(0xFF475569)),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(4, chart.top));
  }

  @override
  bool shouldRepaint(covariant WhoGrowthChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.measurementCm != measurementCm ||
      oldDelegate.weightKg != weightKg;
}

