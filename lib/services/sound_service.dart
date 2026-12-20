import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'storage_service.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final List<AudioPlayer> _pool = [];
  int _idx = 0;
  bool _muted = false;

  bool get isMuted => _muted;

  Future<void> init() async {
    _muted = StorageService.instance.muted;
    for (int i = 0; i < 8; i++) {
      final p = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
      _pool.add(p);
    }
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    await StorageService.instance.setMuted(_muted);
    if (!_muted) play('click.wav');
  }

  void play(String file, {double vol = 0.92}) {
    if (_muted || _pool.isEmpty) return;
    final p = _pool[_idx % _pool.length];
    _idx++;
    p.stop().then((_) {
      p.setVolume(vol);
      p.play(AssetSource('audio/$file'));
    }).catchError((_) {});
  }

  void tapHaptic() => HapticFeedback.selectionClick();
  void dropHaptic() => HapticFeedback.lightImpact();
  void clearHaptic() => HapticFeedback.mediumImpact();
  void megaHaptic() => HapticFeedback.heavyImpact();
}
