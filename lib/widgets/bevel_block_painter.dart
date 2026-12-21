import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../models/themes.dart';

/// Draws any of the 5 distinct block designs (Bevel3D, GlossyJelly, CrystalGem, NeonArcade, WarmWood).
void drawStyledBlock(
  Canvas canvas,
  Rect rect,
  BlockColor c, {
  BlockStyle style = BlockStyle.bevel3D,
  double alpha = 1.0,
  bool highlight = false,
  bool hasGem = false,
  int iceLayers = 0,
}) {
  if (alpha <= 0.01) return;

  Color col(Color src) => highlight
      ? Color.lerp(src, Colors.white, 0.36)!.withValues(alpha: alpha)
      : src.withValues(alpha: alpha);

  switch (style) {
    case BlockStyle.bevel3D:
      _drawBevel3D(canvas, rect, col(c.top), col(c.left), col(c.right), col(c.bottom), col(c.inner), alpha);
      break;
    case BlockStyle.glossyJelly:
      _drawGlossyJelly(canvas, rect, col(c.top), col(c.inner), col(c.bottom), alpha);
      break;
    case BlockStyle.crystalGem:
      _drawCrystalGem(canvas, rect, col(c.top), col(c.left), col(c.right), col(c.bottom), col(c.inner), alpha);
      break;
    case BlockStyle.neonArcade:
      _drawNeonArcade(canvas, rect, col(c.top), col(c.inner), col(c.bottom), alpha);
      break;
    case BlockStyle.warmWood:
      _drawWarmWood(canvas, rect, col(c.top), col(c.inner), col(c.bottom), alpha);
      break;
  }

  // Frozen Ice Overlay (Ice Breaker Challenge Track!)
  if (iceLayers > 0) {
    final iceRect = rect.deflate(1.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(iceRect, Radius.circular(rect.width * 0.14)),
      Paint()..color = const Color(0xFFCCF6FF).withValues(alpha: 0.56 * alpha),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(iceRect, Radius.circular(rect.width * 0.14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withValues(alpha: 0.92 * alpha),
    );
    // Crisp frost diagonal glint
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 * alpha)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(rect.left + rect.width * 0.24, rect.top + rect.height * 0.24),
      Offset(rect.left + rect.width * 0.52, rect.top + rect.height * 0.52),
      p,
    );
    canvas.drawLine(
      Offset(rect.left + rect.width * 0.45, rect.top + rect.height * 0.22),
      Offset(rect.left + rect.width * 0.74, rect.top + rect.height * 0.50),
      p,
    );
  }

  // Collectible Star/Diamond Gem
  if (hasGem) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final s = rect.width * 0.29;
    final gem = Path()
      ..moveTo(cx, cy - s)
      ..lineTo(cx + s * 0.85, cy)
      ..lineTo(cx, cy + s)
      ..lineTo(cx - s * 0.85, cy)
      ..close();
    canvas.drawPath(gem, Paint()..color = const Color(0xFFFFF8D6).withValues(alpha: alpha));
    canvas.drawPath(
      gem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFFFB300).withValues(alpha: alpha),
    );
  }
}

void _drawBevel3D(Canvas canvas, Rect rect, Color top, Color left, Color right, Color bottom, Color inner, double alpha) {
  final b = rect.width * 0.16;
  final l = rect.left, t = rect.top, r = rect.right, bot = rect.bottom;
  canvas.drawPath(Path()..moveTo(l, t)..lineTo(r, t)..lineTo(r - b, t + b)..lineTo(l + b, t + b)..close(), Paint()..color = top);
  canvas.drawPath(Path()..moveTo(l, t)..lineTo(l + b, t + b)..lineTo(l + b, bot - b)..lineTo(l, bot)..close(), Paint()..color = left);
  canvas.drawPath(Path()..moveTo(r, t)..lineTo(r, bot)..lineTo(r - b, bot - b)..lineTo(r - b, t + b)..close(), Paint()..color = right);
  canvas.drawPath(Path()..moveTo(l, bot)..lineTo(l + b, bot - b)..lineTo(r - b, bot - b)..lineTo(r, bot)..close(), Paint()..color = bottom);
  canvas.drawRect(Rect.fromLTRB(l + b, t + b, r - b, bot - b), Paint()..color = inner);
  canvas.drawRect(
    rect.deflate(0.35),
    Paint()..style = PaintingStyle.stroke..strokeWidth = 0.7..color = Colors.black.withValues(alpha: 0.14 * alpha),
  );
}

void _drawGlossyJelly(Canvas canvas, Rect rect, Color top, Color inner, Color bottom, double alpha) {
  final outer = rect.deflate(1.0);
  final rr = RRect.fromRectAndRadius(outer, Radius.circular(rect.width * 0.26));
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, inner, bottom],
      ).createShader(outer),
  );
  // Candy top glossy pill shine
  final shine = Rect.fromLTWH(outer.left + outer.width * 0.16, outer.top + outer.height * 0.10, outer.width * 0.68, outer.height * 0.24);
  canvas.drawRRect(
    RRect.fromRectAndRadius(shine, Radius.circular(outer.height * 0.14)),
    Paint()..color = Colors.white.withValues(alpha: 0.45 * alpha),
  );
  canvas.drawRRect(
    rr,
    Paint()..style = PaintingStyle.stroke..strokeWidth = 1.0..color = bottom.withValues(alpha: 0.65 * alpha),
  );
}

void _drawCrystalGem(Canvas canvas, Rect rect, Color top, Color left, Color right, Color bottom, Color inner, double alpha) {
  final r = rect.deflate(0.8);
  final cx = r.center.dx, cy = r.center.dy;
  final b = r.width * 0.22;
  // Faceted diamond triangles
  canvas.drawPath(Path()..moveTo(r.left, r.top)..lineTo(r.right, r.top)..lineTo(cx, cy)..close(), Paint()..color = top);
  canvas.drawPath(Path()..moveTo(r.left, r.top)..lineTo(cx, cy)..lineTo(r.left, r.bottom)..close(), Paint()..color = left);
  canvas.drawPath(Path()..moveTo(r.right, r.top)..lineTo(r.right, r.bottom)..lineTo(cx, cy)..close(), Paint()..color = right);
  canvas.drawPath(Path()..moveTo(r.left, r.bottom)..lineTo(cx, cy)..lineTo(r.right, r.bottom)..close(), Paint()..color = bottom);
  // Central cut diamond facet
  final mid = Path()
    ..moveTo(cx, r.top + b)
    ..lineTo(r.right - b, cy)
    ..lineTo(cx, r.bottom - b)
    ..lineTo(r.left + b, cy)
    ..close();
  canvas.drawPath(mid, Paint()..color = Color.lerp(inner, Colors.white, 0.22)!.withValues(alpha: alpha));
  canvas.drawPath(mid, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.9..color = Colors.white.withValues(alpha: 0.65 * alpha));
}

void _drawNeonArcade(Canvas canvas, Rect rect, Color top, Color inner, Color bottom, double alpha) {
  final outer = rect.deflate(1.2);
  final rr = RRect.fromRectAndRadius(outer, Radius.circular(rect.width * 0.20));
  canvas.drawRRect(rr, Paint()..color = Color.lerp(bottom, Colors.black, 0.55)!.withValues(alpha: alpha));
  canvas.drawRRect(
    rr,
    Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = top,
  );
  final core = outer.deflate(outer.width * 0.22);
  canvas.drawRRect(
    RRect.fromRectAndRadius(core, Radius.circular(rect.width * 0.10)),
    Paint()..color = inner.withValues(alpha: 0.72 * alpha),
  );
}

void _drawWarmWood(Canvas canvas, Rect rect, Color top, Color inner, Color bottom, double alpha) {
  final outer = rect.deflate(0.9);
  final rr = RRect.fromRectAndRadius(outer, Radius.circular(rect.width * 0.16));
  canvas.drawRRect(rr, Paint()..color = inner);
  // Warm carved inner border
  canvas.drawRRect(
    RRect.fromRectAndRadius(outer.deflate(3.0), Radius.circular(rect.width * 0.10)),
    Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = top.withValues(alpha: 0.75 * alpha),
  );
  // Subtle wood grain lines
  final gp = Paint()..color = bottom.withValues(alpha: 0.28 * alpha)..strokeWidth = 1.1;
  canvas.drawLine(Offset(outer.left + 4, outer.top + outer.height * 0.35), Offset(outer.right - 4, outer.top + outer.height * 0.35), gp);
  canvas.drawLine(Offset(outer.left + 4, outer.top + outer.height * 0.68), Offset(outer.right - 4, outer.top + outer.height * 0.68), gp);
  canvas.drawRRect(
    rr,
    Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = bottom.withValues(alpha: 0.85 * alpha),
  );
}

class ArcadeBoardPainter extends CustomPainter {
  final List<List<CellData?>> grid;
  final BoardTheme theme;
  final BlockStyle blockStyle;
  final BlockPiece? ghostPiece;
  final int ghostR, ghostC;
  final Set<int> previewRows;
  final Set<int> previewCols;
  final List<ClearFlashFx> flashes;
  final List<SparkParticle> particles;
  final List<CalloutPopup> popups;
  final double introProgress;
  final double nowMs;

  ArcadeBoardPainter({
    required this.grid,
    required this.theme,
    required this.blockStyle,
    required this.ghostPiece,
    required this.ghostR,
    required this.ghostC,
    required this.previewRows,
    required this.previewCols,
    required this.flashes,
    required this.particles,
    required this.popups,
    required this.introProgress,
    required this.nowMs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const n = 8;
    final cell = size.width / n;

    canvas.drawRect(Offset.zero & size, Paint()..color = theme.boardBg);

    final linePaint = Paint()
      ..color = theme.gridLine
      ..strokeWidth = 1.0;
    for (int i = 1; i < n; i++) {
      final pos = i * cell;
      canvas.drawLine(Offset(pos, 0), Offset(pos, size.height), linePaint);
      canvas.drawLine(Offset(0, pos), Offset(size.width, pos), linePaint);
    }

    if (introProgress < 1.0) {
      final clearRowLimit = (introProgress * 10.0) - 1.0;
      final demoCol = theme.blockColors.first;
      for (int r = 0; r < n; r++) {
        if (r >= clearRowLimit) {
          for (int c = 0; c < n; c++) {
            final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
            drawStyledBlock(canvas, rect, demoCol, style: blockStyle);
          }
        }
      }
      return;
    }

    // Committed blocks with crisp landing bounce
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final d = grid[r][c];
        if (d == null) continue;
        final baseRect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final age = nowMs - d.placedAtMs;
        Rect drawRect = baseRect;
        if (age >= 0 && age < 160) {
          final t = age / 160.0;
          final sc = t < 0.5
              ? 0.86 + (t / 0.5) * 0.19
              : 1.05 - ((t - 0.5) / 0.5) * 0.05;
          drawRect = Rect.fromCenter(center: baseRect.center, width: cell * sc, height: cell * sc);
        }
        final willClear = previewRows.contains(r) || previewCols.contains(c);
        drawStyledBlock(
          canvas,
          drawRect,
          d.color,
          style: blockStyle,
          highlight: willClear,
          hasGem: d.hasGem,
          iceLayers: d.iceLayers,
        );
      }
    }

    // Crisp magnetic ghost placement preview
    if (ghostPiece != null) {
      final willClear = previewRows.isNotEmpty || previewCols.isNotEmpty;
      for (int i = 0; i < ghostPiece!.cells.length; i++) {
        final dr = ghostPiece!.cells[i][0];
        final dc = ghostPiece!.cells[i][1];
        final rect = Rect.fromLTWH((ghostC + dc) * cell, (ghostR + dr) * cell, cell, cell);
        drawStyledBlock(
          canvas,
          rect,
          ghostPiece!.color,
          style: blockStyle,
          alpha: 0.45,
          highlight: willClear,
          hasGem: ghostPiece!.gemIndex == i,
        );
        canvas.drawRect(
          rect.deflate(1.2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = (willClear ? Colors.white : ghostPiece!.color.bottom).withValues(alpha: 0.65),
        );
      }
    }

    // Line-clear laser glow beams
    for (final fx in flashes) {
      final p = ((nowMs - fx.startMs) / fx.durMs).clamp(0.0, 1.0);
      final alpha = (1.0 - p) * 0.90;
      final rect = fx.isRow
          ? Rect.fromLTWH(0, fx.index * cell, size.width, cell)
          : Rect.fromLTWH(fx.index * cell, 0, cell, size.height);
      canvas.drawRect(
        rect,
        Paint()..color = Color.lerp(fx.color, Colors.white, 0.52)!.withValues(alpha: alpha),
      );
    }

    // Spark & confetti particles
    for (final pt in particles) {
      if (pt.life <= 0) continue;
      final s = pt.size * pt.life;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(pt.x, pt.y), width: s, height: s),
          Radius.circular(s * 0.25),
        ),
        Paint()..color = pt.color.withValues(alpha: pt.life.clamp(0.0, 1.0)),
      );
    }

    // Big juicy arcade popups with bold outline stroke
    for (final pop in popups) {
      if (pop.life <= 0) continue;
      final op = (pop.life * 2.3).clamp(0.0, 1.0);
      final age = max(0.0, nowMs - pop.startMs);
      final popScale = age < 140
          ? 0.55 + (age / 140.0) * 0.64
          : (age < 240 ? 1.19 - ((age - 140) / 100.0) * 0.19 : 1.0);

      final strokePainter = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            fontSize: pop.size,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5.8
              ..strokeJoin = StrokeJoin.round
              ..color = pop.strokeColor.withValues(alpha: op),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final fillPainter = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            fontSize: pop.size,
            fontWeight: FontWeight.w900,
            color: pop.color.withValues(alpha: op),
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.34 * op),
                offset: const Offset(0, 3),
                blurRadius: 5,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final clampedX = pop.x.clamp(fillPainter.width / 2 + 8, size.width - fillPainter.width / 2 - 8);
      final clampedY = pop.y.clamp(fillPainter.height / 2 + 8, size.height - fillPainter.height / 2 - 8);

      canvas.save();
      canvas.translate(clampedX, clampedY);
      canvas.scale(popScale);
      strokePainter.paint(canvas, Offset(-strokePainter.width / 2, -strokePainter.height / 2));
      fillPainter.paint(canvas, Offset(-fillPainter.width / 2, -fillPainter.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ArcadeBoardPainter oldDelegate) => true;
}

class TrayPiecePainter extends CustomPainter {
  final BlockPiece piece;
  final BlockStyle blockStyle;
  final double maxTile;

  TrayPiecePainter({
    required this.piece,
    required this.blockStyle,
    this.maxTile = 22.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rows = piece.rows;
    final cols = piece.cols;
    final tile = min(maxTile, min((size.width - 8) / cols, (size.height - 8) / rows));
    final tw = cols * tile;
    final th = rows * tile;
    final ox = (size.width - tw) / 2;
    final oy = (size.height - th) / 2;

    for (int i = 0; i < piece.cells.length; i++) {
      final r = piece.cells[i][0];
      final c = piece.cells[i][1];
      drawStyledBlock(
        canvas,
        Rect.fromLTWH(ox + c * tile, oy + r * tile, tile, tile),
        piece.color,
        style: blockStyle,
        hasGem: piece.gemIndex == i,
      );
    }
  }

  @override
  bool shouldRepaint(covariant TrayPiecePainter oldDelegate) =>
      oldDelegate.piece != piece || oldDelegate.maxTile != maxTile || oldDelegate.blockStyle != blockStyle;
}
