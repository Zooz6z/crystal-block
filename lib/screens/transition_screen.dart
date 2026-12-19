import 'dart:async';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/game_models.dart';
import '../models/world_theme.dart';
import '../services/sound_service.dart';
import '../widgets/ambient_world_bg.dart';
import 'game_screen.dart';

class TransitionScreen extends StatefulWidget {
  final GameMode mode;
  final int stage;

  const TransitionScreen({
    super.key,
    required this.mode,
    required this.stage,
  });

  @override
  State<TransitionScreen> createState() => _TransitionScreenState();
}

class _TransitionScreenState extends State<TransitionScreen> {
  double _progress = 0.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    SoundService.instance.play('world_morph.wav');
    final start = DateTime.now();
    _timer = Timer.periodic(const Duration(milliseconds: 30), (t) {
      if (!mounted) return;
      final elapsed = DateTime.now().difference(start).inMilliseconds;
      final p = (elapsed / 1050.0).clamp(0.0, 1.0);
      setState(() => _progress = p);
      if (p >= 1.0) {
        t.cancel();
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 360),
            pageBuilder: (_, __, ___) => GameScreen(
              mode: widget.mode,
              initialStage: widget.stage,
            ),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final worldIdx = widget.mode == GameMode.adventure ? (widget.stage - 1) % kWorlds.length : 0;
    final world = kWorlds[worldIdx];
    final targetGems = (6 + widget.stage * 2).clamp(8, 18);

    return Scaffold(
      body: AmbientWorldBackground(
        world: world,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: world.accent.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.sparkles, size: 15, color: world.accent),
                            const SizedBox(width: 6),
                            Text(
                              'عالم ${world.nameAr}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: world.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        widget.mode == GameMode.adventure
                            ? 'المرحلة ${widget.stage}'
                            : 'الوضع الكلاسيكي',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: world.textMain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.mode == GameMode.adventure
                            ? 'الهدف: اجمع $targetGems جواهر كريستال من اللوحة'
                            : 'التصميم يتغير تلقائيًا مع كل 500 نقطة أو تصفية كاملة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: world.textSub,
                        ),
                      ),
                      const SizedBox(height: 22),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 8,
                          backgroundColor: world.boardWell,
                          valueColor: AlwaysStoppedAnimation<Color>(world.accentWarm),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'جاري تجهيز اللوحة والتصميم الجديد...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: world.textSub,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
