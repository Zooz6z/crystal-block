import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _launch(GameMode mode) {
    SoundService.instance.play('click.wav');
    SoundService.instance.tapHaptic();
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, __, ___) => GameScreen(
          mode: mode,
          initialLevel: StorageService.instance.adventureLevel,
        ),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final best = StorageService.instance.bestScore;
    final level = StorageService.instance.adventureLevel;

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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              children: [
                // Top Row: Best Score Crown + Sound Toggle
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD426), size: 30),
                        const SizedBox(width: 6),
                        Text(
                          '$best',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFE15D),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () async {
                        await SoundService.instance.toggleMute();
                        if (mounted) setState(() {});
                      },
                      icon: Icon(
                        SoundService.instance.isMuted
                            ? Icons.volume_off_rounded
                            : Icons.settings_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // Chunky 3D Colorful Arcade Title with Crown
                Column(
                  children: [
                    const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD426), size: 46),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        _LogoLetter('B', Color(0xFFFF9800)),
                        _LogoLetter('L', Color(0xFF42E66B)),
                        _LogoLetter('O', Color(0xFFFF4D5A)),
                        _LogoLetter('C', Color(0xFF36C8FF)),
                        _LogoLetter('K', Color(0xFFA86BFF)),
                      ],
                    ),
                    const Text(
                      'BLAST',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        color: Color(0xFF5CE1FF),
                        height: 0.95,
                        shadows: [
                          Shadow(color: Color(0x660B2878), offset: Offset(0, 5), blurRadius: 6),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ADVENTURE MASTER',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.8,
                        color: const Color(0xFF0A2A66).withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),

                const Spacer(flex: 3),

                // Chunky 3D Glossy Arcade Buttons (Exact video look!)
                _Arcade3DButton(
                  label: 'مغامرة · مرحلة $level',
                  icon: Icons.location_on_rounded,
                  topColor: const Color(0xFFFFB929),
                  lipColor: const Color(0xFFCC7B00),
                  onTap: () => _launch(GameMode.adventure),
                ),
                const SizedBox(height: 16),
                _Arcade3DButton(
                  label: 'الوضع الكلاسيكي',
                  icon: Icons.all_inclusive_rounded,
                  topColor: const Color(0xFF1BD193),
                  lipColor: const Color(0xFF0E9666),
                  onTap: () => _launch(GameMode.classic),
                ),

                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoLetter extends StatelessWidget {
  final String char;
  final Color color;
  const _LogoLetter(this.char, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        char,
        style: TextStyle(
          fontSize: 54,
          fontWeight: FontWeight.w900,
          color: color,
          height: 1.0,
          shadows: const [
            Shadow(color: Color(0x66091E5A), offset: Offset(0, 6), blurRadius: 4),
            Shadow(color: Colors.white54, offset: Offset(0, -1.5), blurRadius: 1),
          ],
        ),
      ),
    );
  }
}

class _Arcade3DButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color topColor;
  final Color lipColor;
  final VoidCallback onTap;

  const _Arcade3DButton({
    required this.label,
    required this.icon,
    required this.topColor,
    required this.lipColor,
    required this.onTap,
  });

  @override
  State<_Arcade3DButton> createState() => _Arcade3DButtonState();
}

class _Arcade3DButtonState extends State<_Arcade3DButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
        height: 62,
        width: double.infinity,
        decoration: BoxDecoration(
          color: widget.topColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: widget.lipColor,
              offset: Offset(0, _pressed ? 2 : 6),
              blurRadius: 0,
            ),
            const BoxShadow(
              color: Color(0x33000000),
              offset: Offset(0, 10),
              blurRadius: 14,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                shadows: [Shadow(color: Color(0x33000000), offset: Offset(0, 2), blurRadius: 2)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
