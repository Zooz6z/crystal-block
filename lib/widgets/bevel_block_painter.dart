import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../models/themes.dart';

/// Draws an authentic crisp 4-sided 3D pyramid-beveled arcade block (flush, zero muddy glow).
void drawBevelBlock(
  Canvas canvas,
  Rect rect,
  BlockColor c, {
  double alpha = 1.0,
  bool highlight = false,
  bool hasGem = false,
}) {
  if (alpha <= 0.01) return;
  final b = rect.width * 0.16; // Bevel thickness
  final l = rect.left;
  final t = rect.top;
  final r = rect.right;
  final bot = rect.bottom;

  Color col(Color src) => highlight
      ? Color.lerp(src, Colors.white, 0.32)!.withValues(alpha: alpha)
      : src.withValues(alpha: alpha);

  // Top bevel trapezoid
  final topPath = Path()
    ..moveTo(l, t)
    ..lineTo(r, t)
    ..lineTo(r - b, t + b)
    ..lineTo(l + b, t + b)
    ..close();
  canvas.drawPath(topPath, Paint()..color = col(c.top));

  // Left bevel trapezoid
  final leftPath = Path()
    ..moveTo(l, t)
    ..lineTo(l + b, t + b)
    ..lineTo(l + b, bot - b)
    ..lineTo(l, bot)
    ..close();
  canvas.drawPath(leftPath, Paint()..color = col(c.left));

  // Right bevel trapezoid
  final rightPath = Path()
    ..moveTo(r, t)
    ..lineTo(r, bot)
    ..lineTo(r - b, bot - b)
    ..lineTo(r - b, t + b)
    ..close();
  canvas.drawPath(rightPath, Paint()..color = col(c.right));

  // Bottom bevel trapezoid
  final botPath = Path()
    ..moveTo(l, bot)
    ..lineTo(l + b, bot - b)
    ..lineTo(r - b, bot - b)
    ..lineTo(r, bot)
    ..close();
  canvas.drawPath(botPath, Paint()..color = col(c.bottom));

  // Crisp inner flat face
  final innerRect = Rect.fromLTRB(l + b, t + b, r - b, bot - b);
  canvas.drawRect(innerRect, Paint()..color = col(c.inner));

  // Subtle crisp outer hairline so adjacent blocks remain sharply defined
  canvas.drawRect(
    rect.deflate(0.35),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.black.withValues(alpha: 0.14 * alpha),
  );

  // Collectible Star/Diamond Gem in Adventure Mode
  if (hasGem) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final s = rect.width * 0.27;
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
        ..strokeWidth = 1.4
        ..color = const Color(0xFFFFB300).withValues(alpha: alpha),
    );
  }
}

class ArcadeBoardPainter extends CustomPainter {
  final List<List<CellData?>> grid;
  final BoardTheme theme;
  final BlockPiece? ghostPiece;
  final int ghostR, ghostC;
  final Set<int> previewRows;
  final Set<int> previewCols;
  final List<ClearFlashFx> flashes;
  final List<SparkParticle> particles;
  final List<CalloutPopup> popups;
  final double introProgress; // 0..1 curtain sweep on start
  final double nowMs;

  ArcadeBoardPainter({
    required this.grid,
    required this.theme,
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

    // Clean board background
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.boardBg);

    // Thin crisp gridlines (exact Block Blast style)
    final linePaint = Paint()
      ..color = theme.gridLine
      ..strokeWidth = 1.0;
    for (int i = 1; i < n; i++) {
      final pos = i * cell;
      canvas.drawLine(Offset(pos, 0), Offset(pos, size.height), linePaint);
      canvas.drawLine(Offset(0, pos), Offset(size.width, pos), linePaint);
    }

    // Intro curtain sweep animation (matches 0:35 in video!)
    if (introProgress < 1.0) {
      final clearRowLimit = (introProgress * 10.0) - 1.0;
      final demoCol = theme.blockColors.first;
      for (int r = 0; r < n; r++) {
        if (r >= clearRowLimit) {
          for (int c = 0; c < n; c++) {
            final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
            drawBevelBlock(canvas, rect, demoCol);
          }
        }
      }
      return;
    }

    // Committed blocks (flush 0-gap!)
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final d = grid[r][c];
        if (d == null) continue;
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final willClear = previewRows.contains(r) || previewCols.contains(c);
        drawBevelBlock(canvas, rect, d.color, highlight: willClear, hasGem: d.hasGem);
      }
    }

    // Ghost placement preview
    if (ghostPiece != null) {
      final willClear = previewRows.isNotEmpty || previewCols.isNotEmpty;
      for (int i = 0; i < ghostPiece!.cells.length; i++) {
        final dr = ghostPiece!.cells[i][0];
        final dc = ghostPiece!.cells[i][1];
        final rect = Rect.fromLTWH((ghostC + dc) * cell, (ghostR + dr) * cell, cell, cell);
        drawBevelBlock(
          canvas,
          rect,
          ghostPiece!.color,
          alpha: 0.44,
          highlight: willClear,
          hasGem: ghostPiece!.gemIndex == i,
        );
      }
    }

    // Line-clear laser glow beams (matches 0:51 in video!)
    for (final fx in flashes) {
      final p = ((nowMs - fx.startMs) / fx.durMs).clamp(0.0, 1.0);
      final alpha = (1.0 - p) * 0.88;
      final rect = fx.isRow
          ? Rect.fromLTWH(0, fx.index * cell, size.width, cell)
          : Rect.fromLTWH(fx.index * cell, 0, cell, size.height);
      canvas.drawRect(
        rect,
        Paint()..color = Color.lerp(fx.color, Colors.white, 0.45)!.withValues(alpha: alpha),
      );
    }

    // Spark particles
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

    // Bouncy "Good!" / "+60" arcade popups
    for (final pop in popups) {
      if (pop.life <= 0) continue;
      final op = (pop.life * 1.6).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            fontSize: pop.size,
            fontWeight: FontWeight.w900,
            color: pop.color.withValues(alpha: op),
            shadows: [
              Shadow(color: Colors.black.withValues(alpha: 0.45 * op), offset: const Offset(0, 2.5), blurRadius: 4),
              Shadow(color: Colors.white.withValues(alpha: 0.85 * op), offset: const Offset(0, -1), blurRadius: 2),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pop.x - tp.width / 2, pop.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant ArcadeBoardPainter oldDelegate) => true;
}

class TrayPiecePainter extends CustomPainter {
  final BlockPiece piece;
  final double maxTile;

  TrayPiecePainter({required this.piece, this.maxTile = 22.0});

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
      drawBevelBlock(
        canvas,
        Rect.fromLTWH(ox + c * tile, oy + r * tile, tile, tile),
        piece.color,
        hasGem: piece.gemIndex == i,
      );
    }
  }

  @override
  bool shouldRepaint(covariant TrayPiecePainter oldDelegate) =>
      oldDelegate.piece != piece || oldDelegate.maxTile != maxTile;
}
