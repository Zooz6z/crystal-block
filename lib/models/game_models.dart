import 'dart:math';
import 'package:flutter/material.dart';
import 'world_theme.dart';

enum GameMode { adventure, classic }

class GridCell {
  final TilePalette palette;
  final bool hasGem;

  const GridCell({required this.palette, this.hasGem = false});
}

class CrystalPiece {
  final List<List<int>> cells;
  final TilePalette palette;
  final int gemCellIdx;

  const CrystalPiece({
    required this.cells,
    required this.palette,
    this.gemCellIdx = -1,
  });

  int get rows {
    int maxR = 0;
    for (final c in cells) {
      if (c[0] > maxR) maxR = c[0];
    }
    return maxR + 1;
  }

  int get cols {
    int maxC = 0;
    for (final c in cells) {
      if (c[1] > maxC) maxC = c[1];
    }
    return maxC + 1;
  }

  CrystalPiece rotatedCW() {
    int maxR = 0;
    for (final c in cells) {
      if (c[0] > maxR) maxR = c[0];
    }
    final raw = cells.map((p) => [p[1], maxR - p[0]]).toList();
    int minR = 99, minC = 99;
    for (final p in raw) {
      if (p[0] < minR) minR = p[0];
      if (p[1] < minC) minC = p[1];
    }
    final normalized = raw.map((p) => [p[0] - minR, p[1] - minC]).toList();
    return CrystalPiece(cells: normalized, palette: palette, gemCellIdx: gemCellIdx);
  }
}

class CrystalParticle {
  double x, y, vx, vy, size, rot, vrot, life, decay;
  final Color color;

  CrystalParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rot,
    required this.vrot,
    required this.color,
    required this.decay,
  }) : life = 1.0;
}

class ClearingCellFx {
  final int r, c;
  final TilePalette palette;
  final bool hasGem;
  final double startMs;
  final double durMs;

  const ClearingCellFx({
    required this.r,
    required this.c,
    required this.palette,
    required this.hasGem,
    required this.startMs,
    required this.durMs,
  });
}

class FloatingPopup {
  double x, y, life;
  final String text;
  final Color color;
  final double fontSize;

  FloatingPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.fontSize,
  }) : life = 1.0;
}

class ShapeDef {
  final int weight;
  final List<List<int>> cells;
  const ShapeDef(this.weight, this.cells);
}

const List<ShapeDef> kShapes = [
  ShapeDef(5,  [[0,0]]),
  ShapeDef(9,  [[0,0],[0,1]]),
  ShapeDef(9,  [[0,0],[1,0]]),
  ShapeDef(11, [[0,0],[0,1],[0,2]]),
  ShapeDef(11, [[0,0],[1,0],[2,0]]),
  ShapeDef(7,  [[0,0],[0,1],[0,2],[0,3]]),
  ShapeDef(7,  [[0,0],[1,0],[2,0],[3,0]]),
  ShapeDef(4,  [[0,0],[0,1],[0,2],[0,3],[0,4]]),
  ShapeDef(4,  [[0,0],[1,0],[2,0],[3,0],[4,0]]),
  ShapeDef(12, [[0,0],[0,1],[1,0],[1,1]]),
  ShapeDef(6,  [[0,0],[0,1],[0,2],[1,0],[1,1],[1,2]]),
  ShapeDef(6,  [[0,0],[0,1],[1,0],[1,1],[2,0],[2,1]]),
  ShapeDef(4,  [[0,0],[0,1],[0,2],[1,0],[1,1],[1,2],[2,0],[2,1],[2,2]]),
  ShapeDef(10, [[0,0],[1,0],[1,1]]),
  ShapeDef(10, [[0,1],[1,0],[1,1]]),
  ShapeDef(10, [[0,0],[0,1],[1,0]]),
  ShapeDef(10, [[0,0],[0,1],[1,1]]),
  ShapeDef(6,  [[0,0],[1,0],[2,0],[2,1]]),
  ShapeDef(6,  [[0,1],[1,1],[2,0],[2,1]]),
  ShapeDef(6,  [[0,0],[0,1],[0,2],[1,0]]),
  ShapeDef(6,  [[0,0],[0,1],[0,2],[1,2]]),
  ShapeDef(6,  [[0,0],[0,1],[0,2],[1,1]]),
  ShapeDef(6,  [[1,0],[1,1],[1,2],[0,1]]),
  ShapeDef(5,  [[0,0],[1,0],[2,0],[1,1]]),
  ShapeDef(5,  [[0,1],[1,1],[2,1],[1,0]]),
  ShapeDef(5,  [[0,0],[0,1],[1,1],[1,2]]),
  ShapeDef(5,  [[0,1],[0,2],[1,0],[1,1]]),
];

CrystalPiece generateRandomPiece(Random rng, {bool allowGem = false}) {
  int total = 0;
  for (final s in kShapes) {
    total += s.weight;
  }
  int roll = rng.nextInt(total);
  ShapeDef chosen = kShapes.first;
  for (final s in kShapes) {
    roll -= s.weight;
    if (roll < 0) {
      chosen = s;
      break;
    }
  }
  final pal = kTilePalettes[rng.nextInt(kTilePalettes.length)];
  final gemIdx = (allowGem && rng.nextDouble() < 0.55)
      ? rng.nextInt(chosen.cells.length)
      : -1;
  return CrystalPiece(cells: chosen.cells, palette: pal, gemCellIdx: gemIdx);
}
