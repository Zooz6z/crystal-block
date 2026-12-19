import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  int get bestScore => _prefs?.getInt('cb_best_score') ?? 0;
  Future<void> setBestScore(int v) async => _prefs?.setInt('cb_best_score', v);

  int get currentStage => (_prefs?.getInt('cb_stage') ?? 1).clamp(1, 999);
  Future<void> setCurrentStage(int v) async => _prefs?.setInt('cb_stage', v);

  int get stagesCleared => _prefs?.getInt('cb_stages_cleared') ?? 0;
  Future<void> setStagesCleared(int v) async => _prefs?.setInt('cb_stages_cleared', v);

  int get streak => (_prefs?.getInt('cb_streak') ?? 1).clamp(1, 9999);
  Future<void> setStreak(int v) async => _prefs?.setInt('cb_streak', v);

  bool get muted => _prefs?.getBool('cb_muted') ?? false;
  Future<void> setMuted(bool v) async => _prefs?.setBool('cb_muted', v);
}
