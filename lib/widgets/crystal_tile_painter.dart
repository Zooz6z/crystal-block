import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../models/world_theme.dart';

void drawCrystalTile(
  Canvas canvas,
  Rect rect,
  TilePalette pal, {
  double alpha = 1.0,
  double scale = 1.0,
  bool glowClear = false,
  bool hasGem = false,
}) {
  if (alpha <= 0.01 || scale <= 0.01) return;
  canvas.save();
  canvas.translate(rect.center.dx, rect.center.dy);
  canvas.scale(scale, scale);
  canvas.translate(-rect.width / 2, -rect.height / 2);

  final localRect = Offset.zero & rect.size;
  final rad = Radius.circular(max(5.0, rect.width * 0.24));
  final rrect = RRect.fromRectAndRadius(localRect, rad);

  // Drop shadow
  final shadowPaint = Paint()
    ..color = (glowClear ? const Color(0x99FFECB2) : const Color(0x58040C14))
        .withValues(alpha: (glowClear ? 0.62 : 0.35) * alpha)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowClear ? 9 : 4);
  canvas.drawRRect(rrect.shift(const Offset(0, 2.5)), shadowPaint);

  // Jewel translucent glass body
  final bodyPaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        pal.top.withValues(alpha: alpha),
        pal.mid.withValues(alpha: alpha),
        pal.bot.withValues(alpha: alpha),
      ],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(localRect);
  canvas.drawRRect(rrect, bodyPaint);

  // Inner optical sheen + bottom caustic light
  canvas.save();
  canvas.clipRRect(rrect.deflate(1.2));
  final sheenRect = Rect.fromLTWH(0, 0, rect.width, rect.height * 0.52);
  canvas.drawRect(
    sheenRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.52 * alpha),
          Colors.white.withValues(alpha: 0.08 * alpha),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(sheenRect),
  );
  final causticRect = Rect.fromLTWH(0, rect.height * 0.45, rect.width, rect.height * 0.55);
  canvas.drawRect(
    causticRect,
    Paint()
      ..shader = RadialGradient(
        center: Alignment.bottomCenter,
        radius: 0.85,
        colors: [
          Colors.white.withValues(alpha: 0.34 * alpha),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(causticRect),
  );
  canvas.restore();

  // Specular rim stroke
  canvas.drawRRect(
    rrect.deflate(0.7),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = glowClear ? 2.1 : 1.2
      ..color = (glowClear ? const Color(0xF5FFFCE0) : pal.rim).withValues(alpha: alpha),
  );

  // Embedded Collectible Diamond Gem
  if (hasGem) {
    final s = rect.width * 0.28;
    final cx = rect.width / 2;
    final cy = rect.height / 2;
    final path = Path()
      ..moveTo(cx, cy - s)
      ..lineTo(cx + s * 0.82, cy)
      ..lineTo(cx, cy + s)
      ..lineTo(cx - s * 0.82, cy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFF9E6).withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFFFD27A).withValues(alpha: alpha),
    );
  } else {
    canvas.drawCircle(
      Offset(rect.width * 0.25, rect.height * 0.23),
      max(1.4, rect.width * 0.055),
      Paint()..color = Colors.white.withValues(alpha: 0.72 * alpha),
    );
  }

  canvas.restore();
}

class BoardPainter extends CustomPainter {
  final List<List<GridCell?>> grid;
  final WorldTheme world;
  final CrystalPiece? previewPiece;
  final int previewR, previewC;
  final Set<int> previewClearRows;
  final Set<int> previewClearCols;
  final List<ClearingCellFx> clearingFx;
  final List<CrystalParticle> particles;
  final List<FloatingPopup> popups;
  final double nowMs;
  final double pad;
  final double gap;

  BoardPainter({
    required this.grid,
    required this.world,
    required this.previewPiece,
    required this.previewR,
    required this.previewC,
    required this.previewClearRows,
    required this.previewClearCols,
    required this.clearingFx,
    required this.particles,
    required this.popups,
    required this.nowMs,
    this.pad = 8.0,
    this.gap = 4.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const n = 8;
    final cell = (size.width - pad * 2 - gap * (n - 1)) / n;

    // Recessed glass board well
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
      Paint()..color = world.boardWell,
    );

    final cellRad = Radius.circular(max(5.0, cell * 0.22));
    final emptyFill = Paint()..color = world.cellFill;
    final emptyStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = world.cellStroke;

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(pad + c * (cell + gap), pad + r * (cell + gap), cell, cell);
        final rr = RRect.fromRectAndRadius(rect, cellRad);
        canvas.drawRRect(rr, emptyFill);
        canvas.drawRRect(rr, emptyStroke);
      }
    }

    // Committed tiles
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final obj = grid[r][c];
        if (obj == null) continue;
        final rect = Rect.fromLTWH(pad + c * (cell + gap), pad + r * (cell + gap), cell, cell);
        final glow = previewClearRows.contains(r) || previewClearCols.contains(c);
        drawCrystalTile(canvas, rect, obj.palette, glowClear: glow, hasGem: obj.hasGem);
      }
    }

    // Ghost preview
    if (previewPiece != null) {
      final willClear = previewClearRows.isNotEmpty || previewClearCols.isNotEmpty;
      for (int i = 0; i < previewPiece!.cells.length; i++) {
        final dr = previewPiece!.cells[i][0];
        final dc = previewPiece!.cells[i][1];
        final rect = Rect.fromLTWH(
          pad + (previewC + dc) * (cell + gap),
          pad + (previewR + dr) * (cell + gap),
          cell,
          cell,
        );
        drawCrystalTile(
          canvas,
          rect,
          previewPiece!.palette,
          alpha: 0.48,
          scale: 0.96,
          glowClear: willClear,
          hasGem: previewPiece!.gemCellIdx == i,
        );
      }
    }

    // Domino clear ripple
    for (final fx in clearingFx) {
      final rect = Rect.fromLTWH(pad + fx.c * (cell + gap), pad + fx.r * (cell + gap), cell, cell);
      if (nowMs < fx.startMs) {
        drawCrystalTile(canvas, rect, fx.palette, scale: 1.05, glowClear: true, hasGem: fx.hasGem);
      } else {
        final p = ((nowMs - fx.startMs) / fx.durMs).clamp(0.0, 1.0);
        drawCrystalTile(
          canvas,
          rect,
          fx.palette,
          alpha: 1.0 - p,
          scale: 1.0 + p * 0.25,
          glowClear: true,
          hasGem: fx.hasGem,
        );
      }
    }

    // Diamond crystal shard particles
    for (final pt in particles) {
      if (pt.life <= 0) continue;
      canvas.save();
      canvas.translate(pt.x, pt.y);
      canvas.rotate(pt.rot);
      final s = pt.size * pt.life;
      final path = Path()
        ..moveTo(0, -s)
        ..lineTo(s * 0.72, 0)
        ..lineTo(0, s)
        ..lineTo(-s * 0.72, 0)
        ..close();
      canvas.drawPath(path, Paint()..color = pt.color.withValues(alpha: pt.life.clamp(0.0, 1.0)));
      canvas.restore();
    }

    // Floating score / combo popups
    for (final pop in popups) {
      if (pop.life <= 0) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            fontSize: pop.fontSize,
            fontWeight: FontWeight.w900,
            color: pop.color.withValues(alpha: (pop.life * 1.4).clamp(0.0, 1.0)),
            shadows: const [Shadow(color: Color(0xC8040C14), blurRadius: 10)],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(pop.x - tp.width / 2, pop.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}

class PiecePreviewPainter extends CustomPainter {
  final CrystalPiece piece;
  final double maxTile;
  final double gap;

  PiecePreviewPainter({
    required this.piece,
    this.maxTile = 22.0,
    this.gap = 2.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rows = piece.rows;
    final cols = piece.cols;
    final tile = min(
      maxTile,
      min(
        (size.width - 8 - (cols - 1) * gap) / cols,
        (size.height - 8 - (rows - 1) * gap) / rows,
      ),
    );
    final tw = cols * tile + (cols - 1) * gap;
    final th = rows * tile + (rows - 1) * gap;
    final ox = (size.width - tw) / 2;
    final oy = (size.height - th) / 2;

    for (int i = 0; i < piece.cells.length; i++) {
      final r = piece.cells[i][0];
      final c = piece.cells[i][1];
      final rect = Rect.fromLTWH(ox + c * (tile + gap), oy + r * (tile + gap), tile, tile);
      drawCrystalTile(canvas, rect, piece.palette, hasGem: piece.gemCellIdx == i);
    }
  }

  @override
  bool shouldRepaint(covariant PiecePreviewPainter oldDelegate) =>
      oldDelegate.piece != piece || oldDelegate.maxTile != maxTile;
}
