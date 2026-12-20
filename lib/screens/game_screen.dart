import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/game_models.dart';
import '../models/world_theme.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/ambient_world_bg.dart';
import '../widgets/crystal_tile_painter.dart';
import 'transition_screen.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final int initialStage;

  const GameScreen({
    super.key,
    required this.mode,
    required this.initialStage,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  static const int _n = 8;
  static const double _pad = 8.0;
  static const double _gap = 4.0;

  final Random _rng = Random();
  final GlobalKey _boardKey = GlobalKey();
  late Ticker _ticker;
  double _nowMs = 0;

  late int _stage;
  late int _worldIdx;
  int _classicWave = 1;
  int _score = 0;
  int _bestScore = 0;
  int _gemsTarget = 8;
  int _gemsCollected = 0;
  int _combo = 0;
  int _movesNoClear = 0;
  bool _reviveUsed = false;
  bool _gameOver = false;
  bool _stageWon = false;

  int _rotCharges = 2;
  int _blastCharges = 1;
  int _shuffleCharges = 1;

  late List<List<GridCell?>> _grid;
  List<CrystalPiece?> _tray = [null, null, null];

  // Dragging state
  int? _draggingSlot;
  Offset? _dragGlobalPos;
  int? _hoverR;
  int? _hoverC;
  bool _hoverValid = false;
  Set<int> _previewClearRows = {};
  Set<int> _previewClearCols = {};

  // Visual FX
  final List<ClearingCellFx> _clearingFx = [];
  final List<CrystalParticle> _particles = [];
  final List<FloatingPopup> _popups = [];

  // Banner Ad
  BannerAd? _bannerAd;
  bool _bannerLoaded = false;

  WorldTheme get _world => kWorlds[_worldIdx % kWorlds.length];

  @override
  void initState() {
    super.initState();
    _stage = widget.initialStage;
    _worldIdx = widget.mode == GameMode.adventure ? (_stage - 1) % kWorlds.length : 0;
    _bestScore = StorageService.instance.bestScore;
    _initBoard();

    _bannerAd = AdService.instance.createBannerAd(
      onLoaded: () {
        if (mounted) setState(() => _bannerLoaded = true);
      },
    );

    _ticker = createTicker((elapsed) {
      final ms = elapsed.inMilliseconds.toDouble();
      _nowMs = ms;
      if (_clearingFx.isNotEmpty || _particles.isNotEmpty || _popups.isNotEmpty) {
        _stepFx();
        if (mounted) setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  void _initBoard() {
    _grid = List.generate(_n, (_) => List<GridCell?>.filled(_n, null));
    _score = 0;
    _combo = 0;
    _movesNoClear = 0;
    _reviveUsed = false;
    _gameOver = false;
    _stageWon = false;
    _rotCharges = 2;
    _blastCharges = 1;
    _shuffleCharges = 1;
    _clearingFx.clear();
    _particles.clear();
    _popups.clear();

    if (widget.mode == GameMode.adventure) {
      _gemsTarget = (6 + _stage * 2).clamp(8, 18);
      _gemsCollected = 0;
      _seedAdventureLayout(_stage);
    }
    _refillTray(ensureFit: true);
  }

  void _seedAdventureLayout(int st) {
    final pattern = st % 4;
    final coords = <List<int>>[];
    if (pattern == 1) {
      coords.addAll([[2,3],[2,4],[3,2],[3,5],[4,2],[4,5],[5,3],[5,4],[3,3],[4,4]]);
    } else if (pattern == 2) {
      for (int r = 1; r <= 6; r++) {
        coords.add([r, 2]);
        coords.add([r, 5]);
      }
    } else if (pattern == 3) {
      coords.addAll([[1,1],[1,6],[6,1],[6,6],[3,3],[3,4],[4,3],[4,4],[2,3],[5,4],[3,1],[4,6]]);
    } else {
      for (int i = 1; i <= 6; i++) {
        coords.add([i, i]);
        coords.add([i, 7 - i]);
      }
    }
    final gems = min(coords.length, max(4, (_gemsTarget * 0.6).ceil()));
    for (int i = 0; i < coords.length; i++) {
      final r = coords[i][0];
      final c = coords[i][1];
      _grid[r][c] = GridCell(
        palette: kTilePalettes[(i + st) % kTilePalettes.length],
        hasGem: i < gems,
      );
    }
  }

  bool _canPlace(CrystalPiece piece, int sr, int sc) {
    for (final p in piece.cells) {
      final r = sr + p[0];
      final c = sc + p[1];
      if (r < 0 || r >= _n || c < 0 || c >= _n) return false;
      if (_grid[r][c] != null) return false;
    }
    return true;
  }

  bool _canFitAnywhere(CrystalPiece piece) {
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (_canPlace(piece, r, c)) return true;
      }
    }
    return false;
  }

  int _countBoardGems() {
    int cnt = 0;
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (_grid[r][c]?.hasGem == true) cnt++;
      }
    }
    return cnt;
  }

  void _refillTray({bool ensureFit = false}) {
    final needGems = widget.mode == GameMode.adventure &&
        (_countBoardGems() + _gemsCollected < _gemsTarget);
    final next = List<CrystalPiece?>.filled(3, null);
    for (int i = 0; i < 3; i++) {
      CrystalPiece? chosen;
      for (int t = 0; t < 20; t++) {
        final cand = generateRandomPiece(_rng, allowGem: needGems);
        if (!ensureFit || _canFitAnywhere(cand)) {
          chosen = cand;
          break;
        }
      }
      next[i] = chosen ?? CrystalPiece(
        cells: const [[0, 0]],
        palette: kTilePalettes[_rng.nextInt(kTilePalettes.length)],
        gemCellIdx: needGems ? 0 : -1,
      );
    }
    if (!next.any((p) => p != null && _canFitAnywhere(p))) {
      for (int s = 0; s < 5; s++) {
        final p = CrystalPiece(
          cells: kShapes[s].cells,
          palette: kTilePalettes[_rng.nextInt(kTilePalettes.length)],
          gemCellIdx: needGems ? 0 : -1,
        );
        if (_canFitAnywhere(p)) {
          next[1] = p;
          break;
        }
      }
    }
    _tray = next;
  }

  void _computeHover(Offset globalPos, CrystalPiece piece) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(globalPos);
    final size = box.size.width;
    final cell = (size - _pad * 2 - _gap * (_n - 1)) / _n;

    final tw = piece.cols * cell + (piece.cols - 1) * _gap;
    final th = piece.rows * cell + (piece.rows - 1) * _gap;
    final lift = max(70.0, th * 0.58 + 34.0);

    final exactC = (local.dx - tw / 2 - _pad) / (cell + _gap);
    final exactR = (local.dy - th / 2 - lift - _pad) / (cell + _gap);

    int bestR = exactR.round();
    int bestC = exactC.round();
    bool valid = _canPlace(piece, bestR, bestC);

    if (!valid) {
      double bestDist = 0.68;
      for (int dr = -1; dr <= 1; dr++) {
        for (int dc = -1; dc <= 1; dc++) {
          final nr = bestR + dr;
          final nc = bestC + dc;
          if (!_canPlace(piece, nr, nc)) continue;
          final d = sqrt(pow(nr - exactR, 2) + pow(nc - exactC, 2));
          if (d < bestDist) {
            bestDist = d;
            bestR = nr;
            bestC = nc;
            valid = true;
          }
        }
      }
    }

    _hoverR = bestR;
    _hoverC = bestC;
    _hoverValid = valid;
    _previewClearRows = {};
    _previewClearCols = {};

    if (valid) {
      final placed = <String>{};
      for (final p in piece.cells) {
        placed.add('${bestR + p[0]},${bestC + p[1]}');
      }
      for (int r = 0; r < _n; r++) {
        bool full = true;
        for (int c = 0; c < _n; c++) {
          if (_grid[r][c] == null && !placed.contains('$r,$c')) {
            full = false;
            break;
          }
        }
        if (full) _previewClearRows.add(r);
      }
      for (int c = 0; c < _n; c++) {
        bool full = true;
        for (int r = 0; r < _n; r++) {
          if (_grid[r][c] == null && !placed.contains('$r,$c')) {
            full = false;
            break;
          }
        }
        if (full) _previewClearCols.add(c);
      }
    }
  }

  void _placePiece(int slotIdx, int sr, int sc) {
    final piece = _tray[slotIdx];
    if (piece == null || !_canPlace(piece, sr, sc)) return;

    for (int i = 0; i < piece.cells.length; i++) {
      final r = sr + piece.cells[i][0];
      final c = sc + piece.cells[i][1];
      _grid[r][c] = GridCell(palette: piece.palette, hasGem: piece.gemCellIdx == i);
    }
    _tray[slotIdx] = null;

    int gained = piece.cells.length * 10;
    SoundService.instance.play('place.wav');
    SoundService.instance.hapticLight();

    final fullRows = <int>[];
    final fullCols = <int>[];
    for (int r = 0; r < _n; r++) {
      if (_grid[r].every((e) => e != null)) fullRows.add(r);
    }
    for (int c = 0; c < _n; c++) {
      bool ok = true;
      for (int r = 0; r < _n; r++) {
        if (_grid[r][c] == null) {
          ok = false;
          break;
        }
      }
      if (ok) fullCols.add(c);
    }

    final totalLines = fullRows.length + fullCols.length;
    int gemsHit = 0;
    bool boardCleared = false;

    if (totalLines > 0) {
      _combo++;
      _movesNoClear = 0;
      final seen = <String>{};
      final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
      final boardW = box?.size.width ?? 320.0;
      final cell = (boardW - _pad * 2 - _gap * (_n - 1)) / _n;

      for (final r in fullRows) {
        for (int c = 0; c < _n; c++) {
          if (seen.add('$r,$c')) _clearCellWithFx(r, c, c * 22.0, cell, () => gemsHit++);
        }
      }
      for (final c in fullCols) {
        for (int r = 0; r < _n; r++) {
          if (seen.add('$r,$c')) _clearCellWithFx(r, c, r * 22.0, cell, () => gemsHit++);
        }
      }

      final linePts = totalLines * 100 * totalLines;
      final comboPts = _combo > 1 ? _combo * 80 : 0;
      int bonus = linePts + comboPts + gemsHit * 40;

      boardCleared = _grid.every((row) => row.every((e) => e == null));
      if (boardCleared) {
        bonus += 500;
        _popups.add(FloatingPopup(
          x: boardW / 2,
          y: boardW / 2 - 26,
          text: 'تصفية كاملة! +500',
          color: const Color(0xFFFFD38C),
          fontSize: 21,
        ));
      }

      gained += bonus;
      SoundService.instance.play(totalLines >= 2 || _combo >= 2 ? 'clear_multi.wav' : 'clear_1.wav');
      if (gemsHit > 0) SoundService.instance.play('gem.wav');
      SoundService.instance.hapticMedium();

      final label = _combo >= 2 ? 'كومبو ×$_combo! +$bonus' : '+$bonus';
      _popups.add(FloatingPopup(
        x: boardW / 2,
        y: boardW * 0.45,
        text: label,
        color: _combo >= 2 ? const Color(0xFFFFD38C) : const Color(0xFF8EF4EA),
        fontSize: _combo >= 2 ? 20 : 17,
      ));
    } else {
      _movesNoClear++;
      if (_movesNoClear >= 3) _combo = 0;
    }

    if (gemsHit > 0 && widget.mode == GameMode.adventure) {
      _gemsCollected = min(_gemsTarget, _gemsCollected + gemsHit);
    }

    _score += gained;
    if (_score > _bestScore) {
      _bestScore = _score;
      StorageService.instance.setBestScore(_bestScore);
    }

    // Classic Auto-Morph World every 500 points or full board clear
    if (widget.mode == GameMode.classic) {
      final nextWave = (_score ~/ 500) + 1;
      if (nextWave > _classicWave || boardCleared) {
        _classicWave = max(_classicWave + 1, nextWave);
        _worldIdx = (_worldIdx + 1) % kWorlds.length;
        SoundService.instance.play('world_morph.wav');
        _showSnack('تغيّر التصميم تلقائيًا: عالم ${_world.nameAr} ✦');
      }
    }

    if (_tray.every((e) => e == null)) {
      _refillTray();
    }

    // Check Stage Win
    if (widget.mode == GameMode.adventure && _gemsCollected >= _gemsTarget) {
      _stageWon = true;
      final storage = StorageService.instance;
      storage.setStagesCleared(storage.stagesCleared + 1);
      storage.setCurrentStage(_stage + 1);
      SoundService.instance.play('stage_win.wav');
      SoundService.instance.hapticHeavy();
      AdService.instance.maybeShowInterstitialAfterStage();
      Future.delayed(const Duration(milliseconds: 460), () {
        if (mounted) _showResultDialog(stageWin: true);
      });
      return;
    }

    // Check Game Over
    final remaining = _tray.whereType<CrystalPiece>().toList();
    if (remaining.isNotEmpty && !remaining.any(_canFitAnywhere)) {
      _gameOver = true;
      SoundService.instance.play('gameover.wav');
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted) _showResultDialog(stageWin: false);
      });
    }
  }

  void _clearCellWithFx(int r, int c, double delayMs, double cell, VoidCallback onGem) {
    final obj = _grid[r][c];
    if (obj == null) return;
    if (obj.hasGem) onGem();
    _clearingFx.add(ClearingCellFx(
      r: r,
      c: c,
      palette: obj.palette,
      hasGem: obj.hasGem,
      startMs: _nowMs + delayMs,
      durMs: 280,
    ));
    final cx = _pad + c * (cell + _gap) + cell / 2;
    final cy = _pad + r * (cell + _gap) + cell / 2;
    for (int i = 0; i < (obj.hasGem ? 8 : 5); i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 1.6 + _rng.nextDouble() * 4.2;
      _particles.add(CrystalParticle(
        x: cx,
        y: cy,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 1.3,
        size: 3.0 + _rng.nextDouble() * 5.0,
        rot: _rng.nextDouble() * pi,
        vrot: (_rng.nextDouble() - 0.5) * 0.22,
        color: i.isEven ? obj.palette.top : const Color(0xFFFFFDF0),
        decay: 0.025 + _rng.nextDouble() * 0.018,
      ));
    }
    _grid[r][c] = null;
  }

  void _stepFx() {
    _clearingFx.removeWhere((fx) => _nowMs >= fx.startMs + fx.durMs);
    for (final p in _particles) {
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.14;
      p.rot += p.vrot;
      p.life -= p.decay;
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final pop in _popups) {
      pop.y -= 1.0;
      pop.life -= 0.02;
    }
    _popups.removeWhere((pop) => pop.life <= 0);
  }

  void _useRotate() {
    if (_gameOver || _stageWon) return;
    if (_rotCharges <= 0) {
      AdService.instance.showRewardedAd(onRewardEarned: () {
        if (!mounted) return;
        setState(() => _rotCharges += 2);
        SoundService.instance.play('gem.wav');
        _showSnack('تم شحن التدوير (+2) ✦');
      });
      return;
    }
    setState(() {
      _rotCharges--;
      _tray = _tray.map((p) => p?.rotatedCW()).toList();
    });
    SoundService.instance.play('pickup.wav');
  }

  void _useBlast() {
    if (_gameOver || _stageWon) return;
    if (_blastCharges <= 0) {
      AdService.instance.showRewardedAd(onRewardEarned: () {
        if (!mounted) return;
        setState(() => _blastCharges += 1);
        SoundService.instance.play('gem.wav');
        _showSnack('تم شحن تفجير الصف ✦');
      });
      return;
    }
    int bestR = -1, bestCnt = 0;
    for (int r = 0; r < _n; r++) {
      final cnt = _grid[r].where((e) => e != null).length;
      if (cnt > bestCnt) {
        bestCnt = cnt;
        bestR = r;
      }
    }
    if (bestR == -1) return;
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    final cell = ((box?.size.width ?? 320.0) - _pad * 2 - _gap * (_n - 1)) / _n;
    int gemsHit = 0;
    setState(() {
      _blastCharges--;
      for (int c = 0; c < _n; c++) {
        _clearCellWithFx(bestR, c, c * 18.0, cell, () => gemsHit++);
      }
      if (gemsHit > 0 && widget.mode == GameMode.adventure) {
        _gemsCollected = min(_gemsTarget, _gemsCollected + gemsHit);
      }
      _score += bestCnt * 15;
    });
    SoundService.instance.play('clear_multi.wav');
    SoundService.instance.hapticHeavy();
  }

  void _useShuffle() {
    if (_gameOver || _stageWon) return;
    if (_shuffleCharges <= 0) {
      AdService.instance.showRewardedAd(onRewardEarned: () {
        if (!mounted) return;
        setState(() => _shuffleCharges += 1);
        SoundService.instance.play('gem.wav');
        _showSnack('تم شحن التبديل ✦');
      });
      return;
    }
    setState(() {
      _shuffleCharges--;
      _refillTray(ensureFit: true);
    });
    SoundService.instance.play('world_morph.wav');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1900),
      ));
  }

  void _showPauseDialog() {
    SoundService.instance.play('click.wav');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _world.bgBase.withValues(alpha: 0.94),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text('إيقاف مؤقت', textAlign: TextAlign.center, style: TextStyle(color: _world.textMain, fontWeight: FontWeight.w900)),
        content: Text('عالم ${_world.nameAr}', textAlign: TextAlign.center, style: TextStyle(color: _world.textSub)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('متابعة اللعب'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => TransitionScreen(mode: widget.mode, stage: _stage)),
              );
            },
            child: const Text('إعادة المرحلة'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('الرئيسية'),
          ),
        ],
      ),
    );
  }

  void _showResultDialog({required bool stageWin}) {
    final nextWorld = kWorlds[_stage % kWorlds.length];
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: _world.bgBase.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          stageWin ? 'أنجزت المرحلة $_stage! ★★★' : 'انتهت الجولة',
          textAlign: TextAlign.center,
          style: TextStyle(color: _world.textMain, fontWeight: FontWeight.w900),
        ),
        content: Text(
          stageWin
              ? 'نقاطك: $_score\nجاهز للانتقال تلقائيًا لعالم "${nextWorld.nameAr}"؟'
              : 'نقاطك: $_score | أعلى رقم: $_bestScore',
          textAlign: TextAlign.center,
          style: TextStyle(color: _world.textSub, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (!stageWin && !_reviveUsed)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                AdService.instance.showRewardedAd(onRewardEarned: () {
                  if (!mounted) return;
                  setState(() {
                    for (int r = 2; r <= 5; r++) {
                      for (int c = 2; c <= 5; c++) {
                        _grid[r][c] = null;
                      }
                    }
                    _reviveUsed = true;
                    _gameOver = false;
                    _refillTray(ensureFit: true);
                  });
                  SoundService.instance.play('stage_win.wav');
                  _showSnack('تم الإحياء! كمل اللعب ✦');
                });
              },
              icon: const Icon(LucideIcons.play),
              label: const Text('إحياء (إعلان مكافأة)'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => TransitionScreen(
                    mode: widget.mode,
                    stage: stageWin ? _stage + 1 : _stage,
                  ),
                ),
              );
            },
            child: Text(stageWin ? 'المرحلة ${_stage + 1} ←' : 'إعادة اللعب'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('الرئيسية'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final objProgress = widget.mode == GameMode.adventure
        ? (_gemsCollected / _gemsTarget).clamp(0.0, 1.0)
        : ((_score - (_classicWave - 1) * 500) / 500.0).clamp(0.0, 1.0);

    return Scaffold(
      body: AmbientWorldBackground(
        world: _world,
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassCard(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.sparkles, size: 15, color: _world.accent),
                                const SizedBox(width: 6),
                                Text(
                                  widget.mode == GameMode.adventure
                                      ? 'المرحلة $_stage · ${_world.nameAr}'
                                      : 'كلاسيك · ${_world.nameAr}',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _world.textMain),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () async {
                                await SoundService.instance.toggleMute();
                                if (mounted) setState(() {});
                              },
                              icon: Icon(
                                SoundService.instance.isMuted ? LucideIcons.volumeX : LucideIcons.volume2,
                                color: _world.textMain,
                              ),
                            ),
                            IconButton(
                              onPressed: _showPauseDialog,
                              icon: Icon(LucideIcons.pause, color: _world.textMain),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // HUD Scoreboard
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('النقاط', style: TextStyle(fontSize: 11, color: _world.textSub, fontWeight: FontWeight.w700)),
                                  Text('$_score', style: TextStyle(fontSize: 22, color: _world.textMain, fontWeight: FontWeight.w900)),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 120,
                              child: Column(
                                children: [
                                  Text(
                                    widget.mode == GameMode.adventure
                                        ? '◆ $_gemsCollected / $_gemsTarget'
                                        : (_combo >= 2 ? 'كومبو ×$_combo' : 'موجة $_classicWave'),
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _world.textMain),
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: objProgress,
                                      minHeight: 6,
                                      backgroundColor: _world.boardWell,
                                      valueColor: AlwaysStoppedAnimation<Color>(_world.accent),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('أعلى رقم', style: TextStyle(fontSize: 11, color: _world.textSub, fontWeight: FontWeight.w700)),
                                  Text('$_bestScore', style: TextStyle(fontSize: 18, color: _world.accentWarm, fontWeight: FontWeight.w900)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 8x8 Board
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: GlassCard(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: CustomPaint(
                                key: _boardKey,
                                painter: BoardPainter(
                                  grid: _grid,
                                  world: _world,
                                  previewPiece: (_draggingSlot != null && _hoverValid) ? _tray[_draggingSlot!] : null,
                                  previewR: _hoverR ?? 0,
                                  previewC: _hoverC ?? 0,
                                  previewClearRows: _previewClearRows,
                                  previewClearCols: _previewClearCols,
                                  clearingFx: _clearingFx,
                                  particles: _particles,
                                  popups: _popups,
                                  nowMs: _nowMs,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Power-ups row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        _PowerChip(world: _world, icon: LucideIcons.rotateCw, label: 'تدوير', count: _rotCharges, onTap: _useRotate),
                        const SizedBox(width: 8),
                        _PowerChip(world: _world, icon: LucideIcons.zap, label: 'تفجير', count: _blastCharges, onTap: _useBlast),
                        const SizedBox(width: 8),
                        _PowerChip(world: _world, icon: LucideIcons.shuffle, label: 'تبديل', count: _shuffleCharges, onTap: _useShuffle),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // 3-Slot Piece Tray
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: GlassCard(
                      child: SizedBox(
                        height: 102,
                        child: Row(
                          children: List.generate(3, (idx) {
                            final piece = _tray[idx];
                            final isDragging = _draggingSlot == idx;
                            final unfit = piece != null && !_canFitAnywhere(piece);
                            return Expanded(
                              child: Listener(
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: (ev) {
                                  if (piece == null || _gameOver || _stageWon) return;
                                  SoundService.instance.play('pickup.wav');
                                  SoundService.instance.hapticLight();
                                  setState(() {
                                    _draggingSlot = idx;
                                    _dragGlobalPos = ev.position;
                                    _computeHover(ev.position, piece);
                                  });
                                },
                                onPointerMove: (ev) {
                                  if (_draggingSlot != idx || piece == null) return;
                                  setState(() {
                                    _dragGlobalPos = ev.position;
                                    _computeHover(ev.position, piece);
                                  });
                                },
                                onPointerUp: (_) {
                                  if (_draggingSlot != idx) return;
                                  setState(() {
                                    if (_hoverValid && _hoverR != null && _hoverC != null) {
                                      _placePiece(idx, _hoverR!, _hoverC!);
                                    } else {
                                      SoundService.instance.play('invalid.wav');
                                    }
                                    _draggingSlot = null;
                                    _dragGlobalPos = null;
                                    _hoverValid = false;
                                    _previewClearRows = {};
                                    _previewClearCols = {};
                                  });
                                },
                                onPointerCancel: (_) {
                                  if (_draggingSlot != idx) return;
                                  setState(() {
                                    _draggingSlot = null;
                                    _dragGlobalPos = null;
                                    _hoverValid = false;
                                  });
                                },
                                child: Opacity(
                                  opacity: isDragging ? 0.14 : (unfit ? 0.34 : 1.0),
                                  child: piece == null
                                      ? const SizedBox.expand()
                                      : CustomPaint(
                                          painter: PiecePreviewPainter(piece: piece, maxTile: 21),
                                          child: const SizedBox.expand(),
                                        ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Persistent Bottom Banner Ad (AdMob)
                  if (_bannerLoaded && _bannerAd != null)
                    SizedBox(
                      width: _bannerAd!.size.width.toDouble(),
                      height: _bannerAd!.size.height.toDouble(),
                      child: AdWidget(ad: _bannerAd!),
                    )
                  else
                    const SizedBox(height: 6),
                ],
              ),

              // Floating Dragged Piece Overlay
              if (_draggingSlot != null && _dragGlobalPos != null && _tray[_draggingSlot!] != null)
                Builder(
                  builder: (_) {
                    final piece = _tray[_draggingSlot!]!;
                    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
                    final cell = ((box?.size.width ?? 320.0) - _pad * 2 - _gap * (_n - 1)) / _n;
                    final w = piece.cols * cell + (piece.cols - 1) * _gap + 12;
                    final h = piece.rows * cell + (piece.rows - 1) * _gap + 12;
                    final lift = max(70.0, h * 0.58 + 34.0);
                    return Positioned(
                      left: _dragGlobalPos!.dx - w / 2,
                      top: _dragGlobalPos!.dy - h / 2 - lift,
                      child: IgnorePointer(
                        child: SizedBox(
                          width: w,
                          height: h,
                          child: CustomPaint(
                            painter: PiecePreviewPainter(piece: piece, maxTile: cell * 0.96, gap: _gap),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PowerChip extends StatelessWidget {
  final WorldTheme world;
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  const _PowerChip({
    required this.world,
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: GlassCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: world.textMain),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: world.textMain)),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: (count > 0 ? world.accent : world.accentWarm).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    count > 0 ? '$count' : '+إعلان',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: count > 0 ? world.textMain : world.accentWarm,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
