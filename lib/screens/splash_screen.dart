import 'dart:async';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../models/world_theme.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_world_bg.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0.15;
  String _status = 'جاري تجهيز العوالم الزجاجية...';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    int step = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 420), (t) {
      step++;
      if (!mounted) return;
      if (step == 1) {
        setState(() {
          _progress = 0.58;
          _status = 'ضبط الأصوات الكريستالية...';
        });
      } else if (step == 2) {
        setState(() {
          _progress = 1.0;
          _status = 'جاهز للعب ✦';
        });
      } else {
        t.cancel();
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 420),
            pageBuilder: (_, __, ___) => const HomeScreen(),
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
    final stage = StorageService.instance.currentStage;
    final world = kWorlds[(stage - 1) % kWorlds.length];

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
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 92,
                          height: 92,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'كريستال بلوك',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: world.textMain,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'عوالم متجددة · صوت كريستالي · Liquid Glass',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: world.textSub,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 8,
                          backgroundColor: world.boardWell,
                          valueColor: AlwaysStoppedAnimation<Color>(world.accent),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _status,
                        style: TextStyle(
                          fontSize: 12.5,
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
