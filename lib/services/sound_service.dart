import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'storage_service.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final List<AudioPlayer> _pool = [];
  int _cursor = 0;
  bool _muted = false;

  bool get isMuted => _muted;

  Future<void> init() async {
    _muted = StorageService.instance.muted;
    for (int i = 0; i < 6; i++) {
      final p = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
      _pool.add(p);
    }
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    await StorageService.instance.setMuted(_muted);
    if (!_muted) {
      play('click.wav');
    }
  }

  void play(String fileName, {double volume = 0.85}) {
    if (_muted || _pool.isEmpty) return;
    final player = _pool[_cursor % _pool.length];
    _cursor++;
    player.stop().then((_) {
      player.setVolume(volume);
      player.play(AssetSource('audio/$fileName'));
    }).catchError((_) {});
  }

  void hapticLight() => HapticFeedback.lightImpact();
  void hapticMedium() => HapticFeedback.mediumImpact();
  void hapticHeavy() => HapticFeedback.heavyImpact();
}
