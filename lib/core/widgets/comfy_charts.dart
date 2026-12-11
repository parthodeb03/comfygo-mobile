// Small chart pieces used by the role dashboards (hotel manager, guide).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/comfy_design.dart';
import 'comfy_ui.dart';

/// Compact stat card: mint icon badge, big value, small label.
class CgStatTile extends StatelessWidget {
  const CgStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    return CgCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: c.gMint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: CgType.t16.copyWith(color: c.text),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CgType.l12.copyWith(
                    fontSize: 11,
                    color: c.text2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One segment of a [CgDonutChart].
class CgChartSlice {
  const CgChartSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

/// Donut chart with a centered headline plus a legend underneath.
class CgDonutChart extends StatelessWidget {
  const CgDonutChart({
    super.key,
    required this.slices,
    required this.centerValue,
    required this.centerLabel,
    this.height = 170,
    this.diameter = 150,
  });

  final List<CgChartSlice> slices;
  final String centerValue;
  final String centerLabel;
  final double height;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(diameter, diameter),
                painter: _CgDonutPainter(
                  values: [for (final slice in slices) slice.value],
                  colors: [for (final slice in slices) slice.color],
                  emptyColor: c.line,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerValue,
                    style: CgType.h1Bold.copyWith(
                      fontSize: 26,
                      color: c.text,
                    ),
                  ),
                  Text(
                    centerLabel,
                    style: CgType.l12.copyWith(color: c.text2),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final slice in slices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: slice.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    slice.label,
                    style: CgType.l12.copyWith(fontSize: 13, color: c.text),
                  ),
                ),
                Text(
                  total == 0
                      ? '0'
                      : '${slice.value.round()} · '
                            '${(slice.value / total * 100).round()}%',
                  style: CgType.l12.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: c.text,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Label + horizontal progress bar + value, e.g. "Rooms · 12/30".
class CgBarRow extends StatelessWidget {
  const CgBarRow({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.fraction,
    required this.color,
    this.labelWidth = 92,
  });

  final String label;
  final String valueLabel;
  final double fraction;
  final Color color;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    final clamped = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CgType.l12.copyWith(fontSize: 12.5, color: c.text2),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  Container(height: 16, color: c.mint),
                  FractionallySizedBox(
                    widthFactor: clamped,
                    child: Container(
                      height: 16,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              valueLabel,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CgType.l12.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CgDonutPainter extends CustomPainter {
  _CgDonutPainter({
    required this.values,
    required this.colors,
    required this.emptyColor,
  });

  final List<double> values;
  final List<Color> colors;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    const stroke = 26.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    if (total <= 0) {
      paint.color = emptyColor;
      canvas.drawCircle(
        size.center(Offset.zero),
        (size.shortestSide - stroke) / 2,
        paint,
      );
      return;
    }

    final rect = Offset.zero & size;
    const gap = 0.04;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      paint.color = colors[i % colors.length];
      canvas.drawArc(
        rect.deflate(stroke / 2),
        start + gap,
        math.max(0.001, sweep - gap * 2),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_CgDonutPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.colors != colors ||
      oldDelegate.emptyColor != emptyColor;
}
