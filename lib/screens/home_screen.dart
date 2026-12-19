import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/game_models.dart';
import '../models/world_theme.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_world_bg.dart';
import 'transition_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _openMode(GameMode mode) {
    SoundService.instance.play('click.wav');
    SoundService.instance.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransitionScreen(
          mode: mode,
          stage: StorageService.instance.currentStage,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;
    final stage = storage.currentStage;
    final world = kWorlds[(stage - 1) % kWorlds.length];

    return Scaffold(
      body: AmbientWorldBackground(
        world: world,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: world.accent.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'المرحلة $stage · ${world.nameAr}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: world.textMain,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await SoundService.instance.toggleMute();
                                    if (mounted) setState(() {});
                                  },
                                  icon: Icon(
                                    SoundService.instance.isMuted
                                        ? LucideIcons.volumeX
                                        : LucideIcons.volume2,
                                    color: world.textMain,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Image.asset(
                                'assets/images/app_icon.png',
                                width: 78,
                                height: 78,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'كريستال بلوك',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: world.textMain,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'كل مرحلة بتخلصها بتفتح عالم وتصميم جديد تلقائيًا',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: world.textSub,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                _StatPill(
                                  label: 'أعلى رقم',
                                  value: '${storage.bestScore}',
                                  valueColor: world.accentWarm,
                                  world: world,
                                ),
                                const SizedBox(width: 8),
                                _StatPill(
                                  label: 'المراحل',
                                  value: '${storage.stagesCleared}',
                                  valueColor: world.accent,
                                  world: world,
                                ),
                                const SizedBox(width: 8),
                                _StatPill(
                                  label: 'السلسلة',
                                  value: '${storage.streak}',
                                  valueColor: world.textMain,
                                  world: world,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ModeActionCard(
                      world: world,
                      icon: LucideIcons.gem,
                      iconBg: world.accent,
                      title: 'مغامرة المراحل',
                      subtitle: 'اجمع الجواهر وخلّص اللوحة لتتغير تلقائيًا للعالم التالي',
                      badge: 'مرحلة $stage',
                      onTap: () => _openMode(GameMode.adventure),
                    ),
                    const SizedBox(height: 12),
                    _ModeActionCard(
                      world: world,
                      icon: LucideIcons.infinity,
                      iconBg: world.accentWarm,
                      title: 'الوضع الكلاسيكي',
                      subtitle: 'لعب لا نهائي وكسر أرقام — التصميم يتغير مع كل موجة',
                      badge: 'لا نهائي',
                      onTap: () => _openMode(GameMode.classic),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final WorldTheme world;

  const _StatPill({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.world,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: world.cellFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: world.cellStroke),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: world.textSub),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: valueColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeActionCard extends StatelessWidget {
  final WorldTheme world;
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  const _ModeActionCard({
    required this.world,
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: iconBg.withValues(alpha: 0.55)),
                ),
                child: Icon(icon, color: world.textMain, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: world.textMain),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: world.textSub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: world.cellFill,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: world.cellStroke),
                ),
                child: Text(
                  badge,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: world.textMain),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
