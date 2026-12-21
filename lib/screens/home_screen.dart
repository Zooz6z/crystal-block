import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'game_screen.dart';
import 'tracks_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _launchClassic() {
    SoundService.instance.play('click.wav');
    SoundService.instance.tapHaptic();
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => const GameScreen(mode: GameMode.classic, initialLevel: 1),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openTracks() {
    SoundService.instance.play('click.wav');
    SoundService.instance.tapHaptic();
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => const TracksScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _showHomeSettings() {
    SoundService.instance.play('click.wav');
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final s = AppStrings.instance;
          final styleIdx = StorageService.instance.blockStyleIndex;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(
              s.t('settings'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(SoundService.instance.isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded),
                    title: Text(SoundService.instance.isMuted ? s.t('sound_on') : s.t('sound_off')),
                    onTap: () async {
                      await SoundService.instance.toggleMute();
                      setDlg(() {});
                      if (mounted) setState(() {});
                    },
                  ),
                  ListTile(
                    leading: Icon(SoundService.instance.isVoiceEnabled
                        ? Icons.record_voice_over_rounded
                        : Icons.voice_over_off_rounded),
                    title: Text(SoundService.instance.isVoiceEnabled ? s.t('voice_off') : s.t('voice_on')),
                    onTap: () async {
                      await SoundService.instance.toggleVoice();
                      setDlg(() {});
                      if (mounted) setState(() {});
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.widgets_rounded),
                    title: Text(s.t('change_block_style', {'name': s.t('style_$styleIdx')})),
                    onTap: () async {
                      final next = (styleIdx + 1) % 5;
                      await StorageService.instance.setBlockStyleIndex(next);
                      SoundService.instance.play('click.wav');
                      setDlg(() {});
                    },
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.language_rounded, size: 20),
                        const SizedBox(width: 6),
                        Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: kSupportedLanguages.map((lang) {
                      final selected = s.code == lang.code;
                      return ChoiceChip(
                        label: Text(
                          lang.nativeName,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF1A6BF0),
                        onSelected: (_) async {
                          SoundService.instance.play('click.wav');
                          await s.setLanguage(lang.code);
                          setDlg(() {});
                          if (mounted) setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(s.t('close'), style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.instance;
    final best = StorageService.instance.bestScore;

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
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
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
                        onPressed: _showHomeSettings,
                        icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 30),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD426), size: 48),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          _LogoLetter('C', Color(0xFFFF9800)),
                          _LogoLetter('U', Color(0xFF42E66B)),
                          _LogoLetter('B', Color(0xFFFF4D5A)),
                          _LogoLetter('E', Color(0xFF36C8FF)),
                        ],
                      ),
                      const Text(
                        'RUSH!',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: Color(0xFFFFE45C),
                          height: 0.95,
                          shadows: [
                            Shadow(color: Color(0x770B2878), offset: Offset(0, 5), blurRadius: 6),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.t('subtitle'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: s.isRtl ? 0.5 : 2.6,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 3),

                _Arcade3DButton(
                  label: s.t('tracks_btn'),
                  icon: Icons.map_rounded,
                  topColor: const Color(0xFFFFB929),
                  lipColor: const Color(0xFFCC7B00),
                  onTap: _openTracks,
                ),
                const SizedBox(height: 16),
                _Arcade3DButton(
                  label: s.t('classic_btn'),
                  icon: Icons.all_inclusive_rounded,
                  topColor: const Color(0xFF1BD193),
                  lipColor: const Color(0xFF0E9666),
                  onTap: _launchClassic,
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
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        char,
        style: TextStyle(
          fontSize: 58,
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
        duration: const Duration(milliseconds: 70),
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
        height: 62,
        width: double.infinity,
        decoration: BoxDecoration(
          color: widget.topColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: widget.lipColor, offset: Offset(0, _pressed ? 2 : 6), blurRadius: 0),
            const BoxShadow(color: Color(0x33000000), offset: Offset(0, 10), blurRadius: 14),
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
                fontSize: 21,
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
