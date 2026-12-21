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

  int getTrackLevel(String trackId) => (_prefs?.getInt('cr_track_$trackId') ?? 1).clamp(1, 999);
  Future<void> setTrackLevel(String trackId, int v) async => _prefs?.setInt('cr_track_$trackId', v);

  bool get muted => _prefs?.getBool('cr_muted') ?? false;
  Future<void> setMuted(bool v) async => _prefs?.setBool('cr_muted', v);

  bool get voiceEnabled => _prefs?.getBool('cr_voice') ?? true;
  Future<void> setVoiceEnabled(bool v) async => _prefs?.setBool('cr_voice', v);

  int get blockStyleIndex => (_prefs?.getInt('cr_block_style') ?? 0).clamp(0, 4);
  Future<void> setBlockStyleIndex(int idx) async => _prefs?.setInt('cr_block_style', idx);

  String get langCode => _prefs?.getString('cr_lang') ?? 'ar';
  Future<void> setLangCode(String code) async => _prefs?.setString('cr_lang', code);
}
