import 'package:flutter/material.dart';

class BlockColor {
  final Color base;
  final Color top;
  final Color left;
  final Color right;
  final Color bottom;
  final Color inner;

  const BlockColor({
    required this.base,
    required this.top,
    required this.left,
    required this.right,
    required this.bottom,
    required this.inner,
  });

  factory BlockColor.fromHex(Color base) {
    final hsl = HSLColor.fromColor(base);
    return BlockColor(
      base: base,
      top: hsl.withLightness((hsl.lightness + 0.20).clamp(0.0, 0.96)).toColor(),
      left: hsl.withLightness((hsl.lightness + 0.08).clamp(0.0, 0.92)).toColor(),
      right: hsl.withLightness((hsl.lightness - 0.12).clamp(0.08, 1.0)).toColor(),
      bottom: hsl.withLightness((hsl.lightness - 0.22).clamp(0.05, 1.0)).toColor(),
      inner: hsl.withLightness((hsl.lightness + 0.03).clamp(0.0, 0.92)).toColor(),
    );
  }
}

class BoardTheme {
  final String name;
  final Color bgColor;
  final Color boardBg;
  final Color boardBorder;
  final Color gridLine;
  final Color scoreColor;
  final Color iconColor;
  final List<BlockColor> blockColors;

  const BoardTheme({
    required this.name,
    required this.bgColor,
    required this.boardBg,
    required this.boardBorder,
    required this.gridLine,
    required this.scoreColor,
    required this.iconColor,
    required this.blockColors,
  });
}

final List<BoardTheme> kBoardThemes = [
  // 0. Exact Mint Glacier from Block Blast video
  BoardTheme(
    name: 'Mint Glacier',
    bgColor: const Color(0xFFD2FFF7),
    boardBg: const Color(0xFFE9FFFC),
    boardBorder: const Color(0xFF66C7B7),
    gridLine: const Color(0xFFC3EFE7),
    scoreColor: const Color(0xFF429E91),
    iconColor: const Color(0xFF43B4A4),
    blockColors: [
      BlockColor.fromHex(const Color(0xFF42CBB8)),
    ],
  ),
  // 1. Classic Royal Blue Multi-Color
  BoardTheme(
    name: 'Classic Arcade',
    bgColor: const Color(0xFF3956A6),
    boardBg: const Color(0xFF1F2D54),
    boardBorder: const Color(0xFF162040),
    gridLine: const Color(0xFF2B3D6B),
    scoreColor: Colors.white,
    iconColor: const Color(0xFF9FB8FF),
    blockColors: [
      BlockColor.fromHex(const Color(0xFFFF5252)),
      BlockColor.fromHex(const Color(0xFFFF9800)),
      BlockColor.fromHex(const Color(0xFFFFD600)),
      BlockColor.fromHex(const Color(0xFF2EE070)),
      BlockColor.fromHex(const Color(0xFF1EC8FF)),
      BlockColor.fromHex(const Color(0xFF4B7BFF)),
    ],
  ),
  // 2. Sky Azure Pastel
  BoardTheme(
    name: 'Sky Azure',
    bgColor: const Color(0xFFD8F1FF),
    boardBg: const Color(0xFFEDF9FF),
    boardBorder: const Color(0xFF68B7E8),
    gridLine: const Color(0xFFC5E6FA),
    scoreColor: const Color(0xFF2E84BD),
    iconColor: const Color(0xFF3A9BDC),
    blockColors: [
      BlockColor.fromHex(const Color(0xFF3EA8F0)),
    ],
  ),
  // 3. Coral Peach
  BoardTheme(
    name: 'Coral Peach',
    bgColor: const Color(0xFFFFE7DF),
    boardBg: const Color(0xFFFFF4F0),
    boardBorder: const Color(0xFFEB8E75),
    gridLine: const Color(0xFFFCD6CA),
    scoreColor: const Color(0xFFD45B42),
    iconColor: const Color(0xFFE2735B),
    blockColors: [
      BlockColor.fromHex(const Color(0xFFF06E58)),
    ],
  ),
  // 4. Sunny Gold
  BoardTheme(
    name: 'Sunny Gold',
    bgColor: const Color(0xFFFFF5CE),
    boardBg: const Color(0xFFFFFBEB),
    boardBorder: const Color(0xFFE6B749),
    gridLine: const Color(0xFFF7E5A3),
    scoreColor: const Color(0xFFC88B14),
    iconColor: const Color(0xFFDBA026),
    blockColors: [
      BlockColor.fromHex(const Color(0xFFF2AE2E)),
    ],
  ),
  // 5. Fresh Emerald
  BoardTheme(
    name: 'Fresh Emerald',
    bgColor: const Color(0xFFD8FBE3),
    boardBg: const Color(0xFFEDFFF3),
    boardBorder: const Color(0xFF5DC480),
    gridLine: const Color(0xFFC0F0D0),
    scoreColor: const Color(0xFF289650),
    iconColor: const Color(0xFF34B362),
    blockColors: [
      BlockColor.fromHex(const Color(0xFF32C46C)),
    ],
  ),
];
