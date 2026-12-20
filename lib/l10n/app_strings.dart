import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class LangOption {
  final String code;
  final String nativeName;
  final bool isRtl;
  const LangOption(this.code, this.nativeName, this.isRtl);
}

const List<LangOption> kSupportedLanguages = [
  LangOption('ar', 'العربية', true),
  LangOption('en', 'English', false),
  LangOption('es', 'Español', false),
  LangOption('fr', 'Français', false),
  LangOption('de', 'Deutsch', false),
  LangOption('tr', 'Türkçe', false),
];

class AppStrings {
  AppStrings._();
  static final AppStrings instance = AppStrings._();

  final ValueNotifier<String> langNotifier = ValueNotifier<String>('ar');

  void init() {
    langNotifier.value = StorageService.instance.langCode;
  }

  String get code => langNotifier.value;

  bool get isRtl => code == 'ar';

  TextDirection get textDirection => isRtl ? TextDirection.rtl : TextDirection.ltr;

  Future<void> setLanguage(String newCode) async {
    langNotifier.value = newCode;
    await StorageService.instance.setLangCode(newCode);
  }

  String t(String key, [Map<String, String>? params]) {
    final map = _dict[code] ?? _dict['en']!;
    String val = map[key] ?? _dict['en']![key] ?? key;
    if (params != null) {
      params.forEach((k, v) => val = val.replaceAll('{$k}', v));
    }
    return val;
  }

  static const Map<String, Map<String, String>> _dict = {
    'ar': {
      'subtitle': 'لعبة الذكاء والسرعة',
      'adventure_btn': 'مغامرة · مرحلة {lv}',
      'classic_btn': 'الوضع الكلاسيكي',
      'stage_badge': 'مرحلة {lv}',
      'settings': 'الإعدادات',
      'sound_on': 'تشغيل الصوت',
      'sound_off': 'كتم الصوت',
      'change_theme': 'تغيير لون التصميم',
      'language': 'اللغة',
      'restart': 'إعادة اللعب',
      'home': 'القائمة الرئيسية',
      'game_over': 'انتهت الجولة!',
      'score_label': 'النقاط',
      'best_label': 'أعلى رقم',
      'revive_btn': 'إحياء مجاني',
      'new_round': 'جولة جديدة',
      'combo': 'كومبو x{n}',
      'new_best': 'رقم قياسي جديد!',
      'perfect_clear': 'مسح كامل!',
      'close': 'إغلاق',
    },
    'en': {
      'subtitle': 'ARCADE PUZZLE RUSH',
      'adventure_btn': 'Adventure · Stage {lv}',
      'classic_btn': 'Classic Mode',
      'stage_badge': 'Stage {lv}',
      'settings': 'Settings',
      'sound_on': 'Enable Sound',
      'sound_off': 'Mute Sound',
      'change_theme': 'Switch Theme',
      'language': 'Language',
      'restart': 'Restart',
      'home': 'Main Menu',
      'game_over': 'Game Over!',
      'score_label': 'Score',
      'best_label': 'Best',
      'revive_btn': 'Free Revive',
      'new_round': 'Play Again',
      'combo': 'COMBO x{n}',
      'new_best': 'NEW BEST!',
      'perfect_clear': 'PERFECT CLEAR!',
      'close': 'Close',
    },
    'es': {
      'subtitle': 'PUZLE ARCADE RÁPIDO',
      'adventure_btn': 'Aventura · Nivel {lv}',
      'classic_btn': 'Modo Clásico',
      'stage_badge': 'Nivel {lv}',
      'settings': 'Ajustes',
      'sound_on': 'Activar Sonido',
      'sound_off': 'Silenciar',
      'change_theme': 'Cambiar Tema',
      'language': 'Idioma',
      'restart': 'Reiniciar',
      'home': 'Menú Principal',
      'game_over': '¡Fin del Juego!',
      'score_label': 'Puntos',
      'best_label': 'Récord',
      'revive_btn': 'Revivir Gratis',
      'new_round': 'Jugar de Nuevo',
      'combo': 'COMBO x{n}',
      'new_best': '¡NUEVO RÉCORD!',
      'perfect_clear': '¡TABLERO LIMPIO!',
      'close': 'Cerrar',
    },
    'fr': {
      'subtitle': 'PUZZLE ARCADE RAPIDE',
      'adventure_btn': 'Aventure · Niv. {lv}',
      'classic_btn': 'Mode Classique',
      'stage_badge': 'Niv. {lv}',
      'settings': 'Paramètres',
      'sound_on': 'Activer le Son',
      'sound_off': 'Couper le Son',
      'change_theme': 'Changer de Thème',
      'language': 'Langue',
      'restart': 'Recommencer',
      'home': 'Menu Principal',
      'game_over': 'Partie Terminée !',
      'score_label': 'Score',
      'best_label': 'Record',
      'revive_btn': 'Continuer Gratuit',
      'new_round': 'Rejouer',
      'combo': 'COMBO x{n}',
      'new_best': 'NOUVEAU RECORD !',
      'perfect_clear': 'PARFAIT !',
      'close': 'Fermer',
    },
    'de': {
      'subtitle': 'SCHNELLES ARCADE-PUZZLE',
      'adventure_btn': 'Abenteuer · Level {lv}',
      'classic_btn': 'Klassisch',
      'stage_badge': 'Level {lv}',
      'settings': 'Einstellungen',
      'sound_on': 'Ton Einschalten',
      'sound_off': 'Stumm Schalten',
      'change_theme': 'Design Wechseln',
      'language': 'Sprache',
      'restart': 'Neu Starten',
      'home': 'Hauptmenü',
      'game_over': 'Spiel Vorbei!',
      'score_label': 'Punkte',
      'best_label': 'Rekord',
      'revive_btn': 'Gratis Weiter',
      'new_round': 'Neue Runde',
      'combo': 'COMBO x{n}',
      'new_best': 'NEUER REKORD!',
      'perfect_clear': 'PERFEKT!',
      'close': 'Schließen',
    },
    'tr': {
      'subtitle': 'HIZLI ARCADE BULMACA',
      'adventure_btn': 'Macera · Bölüm {lv}',
      'classic_btn': 'Klasik Mod',
      'stage_badge': 'Bölüm {lv}',
      'settings': 'Ayarlar',
      'sound_on': 'Sesi Aç',
      'sound_off': 'Sesi Kapat',
      'change_theme': 'Temayı Değiştir',
      'language': 'Dil',
      'restart': 'Yeniden Başlat',
      'home': 'Ana Menü',
      'game_over': 'Oyun Bitti!',
      'score_label': 'Skor',
      'best_label': 'En Yüksek',
      'revive_btn': 'Ücretsiz Devam',
      'new_round': 'Tekrar Oyna',
      'combo': 'KOMBO x{n}',
      'new_best': 'YENİ REKOR!',
      'perfect_clear': 'MÜKEMMEL!',
      'close': 'Kapat',
    },
  };
}
