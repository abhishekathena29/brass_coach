import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// A short, live history of cents away from the nearest note.
class TuningTrailChart extends StatelessWidget {
  const TuningTrailChart({
    super.key,
    required this.samples,
    required this.listening,
    this.noteLabel,
  });

  final List<double?> samples;
  final bool listening;
  final String? noteLabel;

  @override
  Widget build(BuildContext context) {
    AppColors.watch(context);
    final hasSamples = samples.any((sample) => sample != null);
    final latest = samples.whereType<double>().lastOrNull;
    final description = !hasSamples
        ? 'Pitch trail is empty'
        : '${noteLabel ?? 'Note'} pitch trail, latest ${latest!.round()} cents';
    return Semantics(
      label: description,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PITCH TRAIL',
                  style: TextStyle(
                    color: AppColors.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                Flexible(
                  child: Text(
                    noteLabel == null
                        ? (hasSamples ? '±50 cents' : 'Live pitch')
                        : '$noteLabel · ±50 cents',
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TuningTrailPainter(
                        samples: samples,
                        grid: AppColors.border,
                        band: AppColors.sageSoft,
                        center: AppColors.sage,
                        trace: AppColors.primary,
                      ),
                    ),
                  ),
                  if (!hasSamples)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        listening
                            ? 'Play a note to draw your pitch'
                            : 'Start listening to see your pitch',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Earlier',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 11,
                  ),
                ),
                Text(
                  'Latest',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TuningTrailPainter extends CustomPainter {
  const _TuningTrailPainter({
    required this.samples,
    required this.grid,
    required this.band,
    required this.center,
    required this.trace,
  });

  final List<double?> samples;
  final Color grid;
  final Color band;
  final Color center;
  final Color trace;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    double yFor(double cents) =>
        size.height * (50 - cents.clamp(-50, 50)) / 100;

    canvas.drawRect(
      Rect.fromLTRB(0, yFor(8), size.width, yFor(-8)),
      Paint()..color = band.withValues(alpha: 0.65),
    );
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    for (final cents in [-50.0, -25.0, 25.0, 50.0]) {
      final y = yFor(cents);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    canvas.drawLine(
      Offset(0, yFor(0)),
      Offset(size.width, yFor(0)),
      Paint()
        ..color = center
        ..strokeWidth = 1.5,
    );

    if (samples.isEmpty) return;
    final path = Path();
    var drawing = false;
    Offset? latest;
    double? latestValue;
    for (var i = 0; i < samples.length; i++) {
      final value = samples[i];
      if (value == null) {
        drawing = false;
        continue;
      }
      final point = Offset(
        size.width * (60 - samples.length + i) / 59,
        yFor(value),
      );
      if (drawing) {
        path.lineTo(point.dx, point.dy);
      } else {
        path.moveTo(point.dx, point.dy);
      }
      drawing = true;
      latest = point;
      latestValue = value;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = trace
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (latest != null) {
      canvas.drawCircle(
        latest,
        5,
        Paint()..color = latestValue!.abs() <= 8 ? center : trace,
      );
      canvas.drawCircle(latest, 2, Paint()..color = AppColors.card);
    }
  }

  @override
  bool shouldRepaint(covariant _TuningTrailPainter oldDelegate) =>
      !listEquals(oldDelegate.samples, samples) ||
      oldDelegate.grid != grid ||
      oldDelegate.band != band ||
      oldDelegate.center != center ||
      oldDelegate.trace != trace;
}
