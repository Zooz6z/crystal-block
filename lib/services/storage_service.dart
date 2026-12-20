import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  int get bestScore => _prefs?.getInt('cr_best') ?? _prefs?.getInt('bb_best') ?? 0;
  Future<void> setBestScore(int v) async => _prefs?.setInt('cr_best', v);

  int get adventureLevel => (_prefs?.getInt('cr_level') ?? _prefs?.getInt('bb_level') ?? 1).clamp(1, 999);
  Future<void> setAdventureLevel(int v) async => _prefs?.setInt('cr_level', v);

  bool get muted => _prefs?.getBool('cr_muted') ?? false;
  Future<void> setMuted(bool v) async => _prefs?.setBool('cr_muted', v);

  String get langCode => _prefs?.getString('cr_lang') ?? 'ar';
  Future<void> setLangCode(String code) async => _prefs?.setString('cr_lang', code);
}
