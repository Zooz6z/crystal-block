import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'game_screen.dart';

class TracksScreen extends StatefulWidget {
  const TracksScreen({super.key});

  @override
  State<TracksScreen> createState() => _TracksScreenState();
}

class _TracksScreenState extends State<TracksScreen> {
  void _openTrack(GameMode mode) {
    SoundService.instance.play('click.wav');
    SoundService.instance.tapHaptic();
    final lv = StorageService.instance.getTrackLevel(mode.trackId);
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => GameScreen(mode: mode, initialLevel: lv),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.instance;
    final tracks = [
      _TrackSpec(
        mode: GameMode.trackGems,
        title: s.t('track_gems_title'),
        desc: s.t('track_gems_desc'),
        icon: Icons.diamond_rounded,
        colors: const [Color(0xFFFFB929), Color(0xFFFF7A18)],
        lip: const Color(0xFFBA5100),
      ),
      _TrackSpec(
        mode: GameMode.trackIce,
        title: s.t('track_ice_title'),
        desc: s.t('track_ice_desc'),
        icon: Icons.ac_unit_rounded,
        colors: const [Color(0xFF28C8FF), Color(0xFF1976E8)],
        lip: const Color(0xFF0D4EA6),
      ),
      _TrackSpec(
        mode: GameMode.trackScore,
        title: s.t('track_score_title'),
        desc: s.t('track_score_desc'),
        icon: Icons.bolt_rounded,
        colors: const [Color(0xFF9C51FF), Color(0xFFE038A8)],
        lip: const Color(0xFF8C1672),
      ),
      _TrackSpec(
        mode: GameMode.trackCombo,
        title: s.t('track_combo_title'),
        desc: s.t('track_combo_desc'),
        icon: Icons.local_fire_department_rounded,
        colors: const [Color(0xFF1BD193), Color(0xFF0E9F6E)],
        lip: const Color(0xFF086E4B),
      ),
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A56E8), Color(0xFF187DF2), Color(0xFF1A56E8)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        SoundService.instance.play('click.wav');
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.t('tracks_title'),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: tracks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) {
                    final tr = tracks[i];
                    final lv = StorageService.instance.getTrackLevel(tr.mode.trackId);
                    final prog = ((lv - 1) % 50) / 50.0;
                    return GestureDetector(
                      onTap: () => _openTrack(tr.mode),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: tr.colors,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(color: tr.lip, offset: const Offset(0, 6), blurRadius: 0),
                            const BoxShadow(color: Color(0x30000000), offset: Offset(0, 10), blurRadius: 14),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(tr.icon, color: Colors.white, size: 34),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          tr.title,
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.22),
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          s.t('stage_badge', {'lv': '$lv'}),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tr.desc,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(alpha: 0.90),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: prog.clamp(0.06, 1.0),
                                      minHeight: 7,
                                      backgroundColor: Colors.black.withValues(alpha: 0.20),
                                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackSpec {
  final GameMode mode;
  final String title;
  final String desc;
  final IconData icon;
  final List<Color> colors;
  final Color lip;

  const _TrackSpec({
    required this.mode,
    required this.title,
    required this.desc,
    required this.icon,
    required this.colors,
    required this.lip,
  });
}
