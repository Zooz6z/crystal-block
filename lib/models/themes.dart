import 'package:flutter/material.dart';

enum BlockStyle { bevel3D, glossyJelly, crystalGem, neonArcade, warmWood }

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

  factory BlockColor.fromBase(Color c) {
    final hsl = HSLColor.fromColor(c);
    return BlockColor(
      base: c,
      top: hsl.withLightness((hsl.lightness + 0.17).clamp(0.0, 1.0)).toColor(),
      left: hsl.withLightness((hsl.lightness + 0.08).clamp(0.0, 1.0)).toColor(),
      right: hsl.withLightness((hsl.lightness - 0.10).clamp(0.0, 1.0)).toColor(),
      bottom: hsl.withLightness((hsl.lightness - 0.19).clamp(0.0, 1.0)).toColor(),
      inner: c,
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
  // 1. Mint Glacier (Bright signature palette)
  BoardTheme(
    name: 'Mint Glacier',
    bgColor: const Color(0xFFD2FFF7),
    boardBg: const Color(0xFFE9FFFC),
    boardBorder: const Color(0xFF66C7B7),
    gridLine: const Color(0xFFC3EFE7),
    scoreColor: const Color(0xFF1F9A8A),
    iconColor: const Color(0xFF39B9A6),
    blockColors: [
      BlockColor.fromBase(const Color(0xFF42CBB8)),
      BlockColor.fromBase(const Color(0xFF2EB5E5)),
      BlockColor.fromBase(const Color(0xFFFF8F3F)),
    ],
  ),
  // 2. Classic Royal Arcade (Vibrant multi-color!)
  BoardTheme(
    name: 'Royal Arcade',
    bgColor: const Color(0xFF2E54B3),
    boardBg: const Color(0xFF1F3878),
    boardBorder: const Color(0xFF4F7CE6),
    gridLine: const Color(0xFF2B4894),
    scoreColor: Colors.white,
    iconColor: const Color(0xFFDCE7FF),
    blockColors: [
      BlockColor.fromBase(const Color(0xFFFF5252)),
      BlockColor.fromBase(const Color(0xFFFFB300)),
      BlockColor.fromBase(const Color(0xFF2EE070)),
      BlockColor.fromBase(const Color(0xFF2CC5FF)),
      BlockColor.fromBase(const Color(0xFF9F6BFF)),
    ],
  ),
  // 3. Peach Sunset
  BoardTheme(
    name: 'Peach Sunset',
    bgColor: const Color(0xFFFFEFE0),
    boardBg: const Color(0xFFFFF8F2),
    boardBorder: const Color(0xFFE89A63),
    gridLine: const Color(0xFFF3DAC6),
    scoreColor: const Color(0xFFD9641E),
    iconColor: const Color(0xFFE07A38),
    blockColors: [
      BlockColor.fromBase(const Color(0xFFFF8243)),
      BlockColor.fromBase(const Color(0xFFFF5C77)),
      BlockColor.fromBase(const Color(0xFFFFB830)),
    ],
  ),
  // 4. Sky Lavender
  BoardTheme(
    name: 'Sky Lavender',
    bgColor: const Color(0xFFECE9FF),
    boardBg: const Color(0xFFF7F5FF),
    boardBorder: const Color(0xFF8B7CE8),
    gridLine: const Color(0xFFDAD4F7),
    scoreColor: const Color(0xFF5D48C7),
    iconColor: const Color(0xFF7763E0),
    blockColors: [
      BlockColor.fromBase(const Color(0xFF836FFF)),
      BlockColor.fromBase(const Color(0xFF42C2FF)),
      BlockColor.fromBase(const Color(0xFFFF6EC7)),
    ],
  ),
  // 5. Cyber Midnight (Awesome with Neon Arcade blocks!)
  BoardTheme(
    name: 'Cyber Midnight',
    bgColor: const Color(0xFF121831),
    boardBg: const Color(0xFF1B2447),
    boardBorder: const Color(0xFF3E52A0),
    gridLine: const Color(0xFF273363),
    scoreColor: const Color(0xFF6EF7FF),
    iconColor: const Color(0xFF9FB4FF),
    blockColors: [
      BlockColor.fromBase(const Color(0xFF00E5FF)),
      BlockColor.fromBase(const Color(0xFFFF3D8B)),
      BlockColor.fromBase(const Color(0xFF76FF03)),
      BlockColor.fromBase(const Color(0xFFFFD600)),
    ],
  ),
];
