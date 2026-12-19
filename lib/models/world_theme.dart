import 'package:flutter/material.dart';

class TilePalette {
  final Color top;
  final Color mid;
  final Color bot;
  final Color rim;

  const TilePalette({
    required this.top,
    required this.mid,
    required this.bot,
    required this.rim,
  });
}

class WorldTheme {
  final String id;
  final String nameAr;
  final bool isLight;
  final Color bgBase;
  final Color orb1;
  final Color orb2;
  final Color orb3;
  final Color textMain;
  final Color textSub;
  final Color accent;
  final Color accentWarm;
  final Color boardWell;
  final Color cellFill;
  final Color cellStroke;

  const WorldTheme({
    required this.id,
    required this.nameAr,
    required this.isLight,
    required this.bgBase,
    required this.orb1,
    required this.orb2,
    required this.orb3,
    required this.textMain,
    required this.textSub,
    required this.accent,
    required this.accentWarm,
    required this.boardWell,
    required this.cellFill,
    required this.cellStroke,
  });
}

/// Six curated mineral & optical Liquid Glass worlds (Zero generic purple / Zero neon).
const List<WorldTheme> kWorlds = [
  WorldTheme(
    id: 'lagoon',
    nameAr: 'البحر العميق',
    isLight: false,
    bgBase: Color(0xFF08131B),
    orb1: Color(0x7A1A8698),
    orb2: Color(0x47D68C4A),
    orb3: Color(0x57228872),
    textMain: Color(0xFFF4F8FB),
    textSub: Color(0xC2DEEEF8),
    accent: Color(0xFF38C2B8),
    accentWarm: Color(0xFFEBA558),
    boardWell: Color(0x8A040C14),
    cellFill: Color(0x0DFFFFFF),
    cellStroke: Color(0x14FFFFFF),
  ),
  WorldTheme(
    id: 'amber',
    nameAr: 'كهرمان الصحراء',
    isLight: false,
    bgBase: Color(0xFF19110A),
    orb1: Color(0x7ADA8638),
    orb2: Color(0x57BA4E38),
    orb3: Color(0x47A48444),
    textMain: Color(0xFFFDF6EE),
    textSub: Color(0xC2F8E4CE),
    accent: Color(0xFFE59A47),
    accentWarm: Color(0xFFF3C46B),
    boardWell: Color(0x8F120A04),
    cellFill: Color(0x0EFFF0DC),
    cellStroke: Color(0x17FFE2C4),
  ),
  WorldTheme(
    id: 'glacier',
    nameAr: 'قمة الجليد',
    isLight: true,
    bgBase: Color(0xFFE5EFF6),
    orb1: Color(0x6B5CB2D6),
    orb2: Color(0x57ECB680),
    orb3: Color(0x5C68C6B0),
    textMain: Color(0xFF0F2332),
    textSub: Color(0xB30F2332),
    accent: Color(0xFF148F8B),
    accentWarm: Color(0xFFC97428),
    boardWell: Color(0x75B6CEE0),
    cellFill: Color(0x8FFFFFFF),
    cellStroke: Color(0x140F2332),
  ),
  WorldTheme(
    id: 'emerald',
    nameAr: 'واحة الزمرد',
    isLight: false,
    bgBase: Color(0xFF091812),
    orb1: Color(0x7A269A6C),
    orb2: Color(0x47C4A644),
    orb3: Color(0x571C7A76),
    textMain: Color(0xFFF2FBF6),
    textSub: Color(0xC2D6F2E4),
    accent: Color(0xFF3EC48F),
    accentWarm: Color(0xFFE9C15A),
    boardWell: Color(0x8F04100B),
    cellFill: Color(0x0DEBFFF5),
    cellStroke: Color(0x16D7FFEB),
  ),
  WorldTheme(
    id: 'coral',
    nameAr: 'غروب المرجان',
    isLight: false,
    bgBase: Color(0xFF1A0E12),
    orb1: Color(0x75D85E6C),
    orb2: Color(0x57E89854),
    orb3: Color(0x5294485C),
    textMain: Color(0xFFFDF4F6),
    textSub: Color(0xC2F8DEE2),
    accent: Color(0xFFE46C7A),
    accentWarm: Color(0xFFF2B166),
    boardWell: Color(0x8F14080C),
    cellFill: Color(0x0EFFEBEE),
    cellStroke: Color(0x16FFDCE2),
  ),
  WorldTheme(
    id: 'sapphire',
    nameAr: 'ليل السافير',
    isLight: false,
    bgBase: Color(0xFF0A1220),
    orb1: Color(0x7A2E76C6),
    orb2: Color(0x5240A8BA),
    orb3: Color(0x3DD09A58),
    textMain: Color(0xFFF2F7FD),
    textSub: Color(0xC2D6E8FA),
    accent: Color(0xFF4CA2EB),
    accentWarm: Color(0xFFEFB364),
    boardWell: Color(0x8F050B16),
    cellFill: Color(0x0DE8F4FF),
    cellStroke: Color(0x16D6EAFF),
  ),
];

const List<TilePalette> kTilePalettes = [
  TilePalette(top: Color(0xFF5ADBC9), mid: Color(0xFF24A89C), bot: Color(0xFF136B66), rim: Color(0xD9E1FFFA)),
  TilePalette(top: Color(0xFFFFD38C), mid: Color(0xFFE89B44), bot: Color(0xFFA65E18), rim: Color(0xDCFFF5DE)),
  TilePalette(top: Color(0xFF8DD0FF), mid: Color(0xFF3A92DD), bot: Color(0xFF1A5692), rim: Color(0xD9E4F5FF)),
  TilePalette(top: Color(0xFFFFA6AE), mid: Color(0xFFE06070), bot: Color(0xFF982E3E), rim: Color(0xD6FFE8EC)),
  TilePalette(top: Color(0xFFBEE68C), mid: Color(0xFF78B548), bot: Color(0xFF447622), rim: Color(0xD6F0FFDE)),
  TilePalette(top: Color(0xFFF5B690), mid: Color(0xFFCC7248), bot: Color(0xFF863E1E), rim: Color(0xD6FFEEE2)),
];
