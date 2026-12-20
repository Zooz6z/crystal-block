import 'dart:math';
import 'package:flutter/material.dart';
import 'themes.dart';

enum GameMode { adventure, classic }

class BlockPiece {
  final List<List<int>> cells;
  final BlockColor color;
  final int gemIndex;

  const BlockPiece({
    required this.cells,
    required this.color,
    this.gemIndex = -1,
  });

  int get rows {
    int m = 0;
    for (final p in cells) {
      if (p[0] > m) m = p[0];
    }
    return m + 1;
  }

  int get cols {
    int m = 0;
    for (final p in cells) {
      if (p[1] > m) m = p[1];
    }
    return m + 1;
  }
}

class CellData {
  final BlockColor color;
  final bool hasGem;
  final double placedAtMs;
  const CellData({
    required this.color,
    this.hasGem = false,
    this.placedAtMs = -1000.0,
  });
}

class ClearFlashFx {
  final bool isRow;
  final int index;
  final Color color;
  final double startMs;
  final double durMs;

  const ClearFlashFx({
    required this.isRow,
    required this.index,
    required this.color,
    required this.startMs,
    required this.durMs,
  });
}

class SparkParticle {
  double x, y, vx, vy, size, life, decay;
  final Color color;
  SparkParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.decay,
  }) : life = 1.0;
}

class CalloutPopup {
  double x, y, life;
  final double decay;
  final double riseSpeed;
  final String text;
  final Color color;
  final Color strokeColor;
  final double size;
  final double startMs;

  CalloutPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.size,
    required this.startMs,
    this.strokeColor = Colors.white,
    this.decay = 0.015,
    this.riseSpeed = 0.85,
  }) : life = 1.0;
}

class ShapeSpec {
  final int w;
  final List<List<int>> cells;
  const ShapeSpec(this.w, this.cells);
}

const List<ShapeSpec> kBlockShapes = [
  // Lines
  ShapeSpec(8,  [[0,0],[0,1]]),
  ShapeSpec(8,  [[0,0],[1,0]]),
  ShapeSpec(11, [[0,0],[0,1],[0,2]]),
  ShapeSpec(11, [[0,0],[1,0],[2,0]]),
  ShapeSpec(8,  [[0,0],[0,1],[0,2],[0,3]]),
  ShapeSpec(8,  [[0,0],[1,0],[2,0],[3,0]]),
  ShapeSpec(5,  [[0,0],[0,1],[0,2],[0,3],[0,4]]),
  ShapeSpec(5,  [[0,0],[1,0],[2,0],[3,0],[4,0]]),
  // Squares & Rectangles
  ShapeSpec(12, [[0,0],[0,1],[1,0],[1,1]]),
  ShapeSpec(7,  [[0,0],[0,1],[0,2],[1,0],[1,1],[1,2]]),
  ShapeSpec(7,  [[0,0],[0,1],[1,0],[1,1],[2,0],[2,1]]),
  ShapeSpec(5,  [[0,0],[0,1],[0,2],[1,0],[1,1],[1,2],[2,0],[2,1],[2,2]]),
  // Diagonals
  ShapeSpec(7,  [[0,0],[1,1]]),
  ShapeSpec(7,  [[0,1],[1,0]]),
  ShapeSpec(6,  [[0,0],[1,1],[2,2]]),
  ShapeSpec(6,  [[0,2],[1,1],[2,0]]),
  // L & Corners
  ShapeSpec(10, [[0,0],[1,0],[1,1]]),
  ShapeSpec(10, [[0,1],[1,0],[1,1]]),
  ShapeSpec(10, [[0,0],[0,1],[1,0]]),
  ShapeSpec(10, [[0,0],[0,1],[1,1]]),
  ShapeSpec(6,  [[0,0],[1,0],[2,0],[2,1]]),
  ShapeSpec(6,  [[0,1],[1,1],[2,0],[2,1]]),
  ShapeSpec(6,  [[0,0],[0,1],[0,2],[1,0]]),
  ShapeSpec(6,  [[0,0],[0,1],[0,2],[1,2]]),
  ShapeSpec(5,  [[0,0],[1,0],[2,0],[2,1],[2,2]]),
  ShapeSpec(5,  [[0,2],[1,2],[2,0],[2,1],[2,2]]),
  // T & Z
  ShapeSpec(7,  [[0,0],[0,1],[0,2],[1,1]]),
  ShapeSpec(7,  [[1,0],[1,1],[1,2],[0,1]]),
  ShapeSpec(6,  [[0,0],[1,0],[2,0],[1,1]]),
  ShapeSpec(6,  [[0,1],[1,1],[2,1],[1,0]]),
  ShapeSpec(5,  [[0,0],[0,1],[1,1],[1,2]]),
  ShapeSpec(5,  [[0,1],[0,2],[1,0],[1,1]]),
];

BlockPiece createRandomPiece(Random rng, BoardTheme theme, {bool allowGem = false}) {
  int total = 0;
  for (final s in kBlockShapes) {
    total += s.w;
  }
  int roll = rng.nextInt(total);
  ShapeSpec chosen = kBlockShapes.first;
  for (final s in kBlockShapes) {
    roll -= s.w;
    if (roll < 0) {
      chosen = s;
      break;
    }
  }
  final color = theme.blockColors[rng.nextInt(theme.blockColors.length)];
  final gemIdx = (allowGem && rng.nextDouble() < 0.5) ? rng.nextInt(chosen.cells.length) : -1;
  return BlockPiece(cells: chosen.cells, color: color, gemIndex: gemIdx);
}
