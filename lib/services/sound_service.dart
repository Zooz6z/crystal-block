import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import 'storage_service.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final List<AudioPlayer> _sfxPool = [];
  late AudioPlayer _voicePlayer;
  int _idx = 0;
  bool _muted = false;
  bool _voiceEnabled = true;

  bool get isMuted => _muted;
  bool get isVoiceEnabled => _voiceEnabled;

  Future<void> init() async {
    _muted = StorageService.instance.muted;
    _voiceEnabled = StorageService.instance.voiceEnabled;
    for (int i = 0; i < 8; i++) {
      final p = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
      _sfxPool.add(p);
    }
    _voicePlayer = AudioPlayer();
    await _voicePlayer.setPlayerMode(PlayerMode.mediaPlayer);
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    await StorageService.instance.setMuted(_muted);
    if (!_muted) play('click.wav');
  }

  Future<void> toggleVoice() async {
    _voiceEnabled = !_voiceEnabled;
    await StorageService.instance.setVoiceEnabled(_voiceEnabled);
    if (_voiceEnabled && !_muted) {
      playVoice('good');
    }
  }

  void play(String file, {double vol = 0.90}) {
    if (_muted || _sfxPool.isEmpty) return;
    final p = _sfxPool[_idx % _sfxPool.length];
    _idx++;
    p.stop().then((_) {
      p.setVolume(vol);
      p.play(AssetSource('audio/$file'));
    }).catchError((_) {});
  }

  /// Plays realistic human voice announcer (AR when Arabic selected, EN otherwise)
  void playVoice(String tierKey) {
    if (_muted || !_voiceEnabled) return;
    final prefix = AppStrings.instance.code == 'ar' ? 'ar' : 'en';
    final asset = 'audio/${prefix}_$tierKey.wav';
    _voicePlayer.stop().then((_) {
      _voicePlayer.setVolume(1.0);
      _voicePlayer.play(AssetSource(asset));
    }).catchError((_) {});
  }

  void tapHaptic() => HapticFeedback.selectionClick();
  void dropHaptic() => HapticFeedback.lightImpact();
  void clearHaptic() => HapticFeedback.mediumImpact();
  void megaHaptic() => HapticFeedback.heavyImpact();
}
