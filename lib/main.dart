import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'l10n/app_strings.dart';
import 'screens/splash_screen.dart';
import 'services/ad_service.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await StorageService.instance.init();
  AppStrings.instance.init();
  await SoundService.instance.init();
  AdService.instance.init();

  runApp(const CubeRushApp());
}

class CubeRushApp extends StatelessWidget {
  const CubeRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppStrings.instance.langNotifier,
      builder: (_, __, ___) {
        return MaterialApp(
          title: 'Cube Rush',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            textTheme: GoogleFonts.cairoTextTheme(),
            useMaterial3: true,
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: AppStrings.instance.textDirection,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
