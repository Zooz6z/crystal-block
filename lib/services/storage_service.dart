import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  int get bestScore => _prefs?.getInt('bb_best') ?? 0;
  Future<void> setBestScore(int v) async => _prefs?.setInt('bb_best', v);

  int get adventureLevel => (_prefs?.getInt('bb_level') ?? 1).clamp(1, 999);
  Future<void> setAdventureLevel(int v) async => _prefs?.setInt('bb_level', v);

  bool get muted => _prefs?.getBool('bb_muted') ?? false;
  Future<void> setMuted(bool v) async => _prefs?.setBool('bb_muted', v);
}
