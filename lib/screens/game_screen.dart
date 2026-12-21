import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../l10n/app_strings.dart';
import '../models/game_models.dart';
import '../models/themes.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/bevel_block_painter.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final int initialLevel;

  const GameScreen({
    super.key,
    required this.mode,
    required this.initialLevel,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  static const int _n = 8;

  final Random _rng = Random();
  final GlobalKey _boardKey = GlobalKey();
  late Ticker _ticker;
  double _nowMs = 0;

  late int _level;
  int _themeIdx = 0;
  int _blockStyleIdx = 0;
  int _classicWave = 1;

  int _score = 0;
  double _displayScore = 0;
  int _bestScore = 0;
  bool _beatBestThisRound = false;

  int _combo = 0;
  int _noClearStreak = 0;
  int _combosEarned = 0;

  // Track targets
  int _gemsTarget = 8;
  int _gemsGot = 0;
  int _iceTotal = 0;
  int _scoreTarget = 5000;
  int _comboTarget = 4;

  bool _reviveUsed = false;
  bool _gameOver = false;
  bool _stageWon = false;

  double _introStartMs = 0;
  double _introProgress = 0.0;

  late List<List<CellData?>> _grid;
  List<BlockPiece?> _tray = [null, null, null];

  // ZERO-LAG 1:1 INSTANT DRAG STATE
  int? _dragSlot;
  Offset? _dragPos;
  double _dragStartMs = 0;
  int? _hoverR;
  int? _hoverC;
  bool _hoverValid = false;
  Set<int> _previewRows = {};
  Set<int> _previewCols = {};

  final List<ClearFlashFx> _flashes = [];
  final List<SparkParticle> _particles = [];
  final List<CalloutPopup> _popups = [];

  BannerAd? _banner;
  bool _bannerReady = false;

  BoardTheme get _theme => kBoardThemes[_themeIdx % kBoardThemes.length];
  BlockStyle get _blockStyle => BlockStyle.values[_blockStyleIdx % BlockStyle.values.length];

  /// Active explosive score multiplier (x1 -> x2 -> x3 -> x5 -> x8 -> x10)
  int get _multiplier {
    if (_combo <= 1) return 1;
    if (_combo == 2) return 2;
    if (_combo == 3) return 3;
    if (_combo == 4) return 5;
    if (_combo == 5) return 8;
    return 10;
  }

  /// Smart dynamic lift: generous finger clearance in middle/top, smoothly eases near bottom row
  /// so placing pieces in the last row & bottom corners is effortless!
  double _computeDynamicLift(double fingerLocalY, double boardH, double pieceH) {
    final baseLift = pieceH * 0.5 + 68.0;
    final bottomLift = pieceH * 0.5 + 14.0;
    // Start easing smoothly when finger enters bottom 42% of board down to below board edge
    final startEaseY = boardH * 0.58;
    final endEaseY = boardH + 45.0;
    final t = ((fingerLocalY - startEaseY) / (endEaseY - startEaseY)).clamp(0.0, 1.0);
    return baseLift + (bottomLift - baseLift) * t;
  }

  @override
  void initState() {
    super.initState();
    _level = widget.initialLevel;
    _themeIdx = widget.mode.isTrack ? (_level - 1) % kBoardThemes.length : 0;
    _blockStyleIdx = StorageService.instance.blockStyleIndex;
    _bestScore = StorageService.instance.bestScore;
    _setupRound();

    _banner = AdService.instance.createBanner(onLoaded: () {
      if (mounted) setState(() => _bannerReady = true);
    });

    _ticker = createTicker((elapsed) {
      _nowMs = elapsed.inMilliseconds.toDouble();
      bool dirty = false;

      if (_introProgress < 1.0) {
        _introProgress = ((_nowMs - _introStartMs) / 460.0).clamp(0.0, 1.0);
        dirty = true;
      }

      if ((_score - _displayScore).abs() > 0.5) {
        _displayScore += (_score - _displayScore) * 0.24;
        if ((_score - _displayScore).abs() <= 1.0) {
          _displayScore = _score.toDouble();
        }
        dirty = true;
      }

      if (_dragSlot != null && (_nowMs - _dragStartMs) < 130) {
        dirty = true;
      }

      for (int r = 0; r < _n; r++) {
        for (int c = 0; c < _n; c++) {
          final d = _grid[r][c];
          if (d != null && (_nowMs - d.placedAtMs) < 170) {
            dirty = true;
          }
        }
      }

      if (_flashes.isNotEmpty || _particles.isNotEmpty || _popups.isNotEmpty) {
        _flashes.removeWhere((f) => _nowMs >= f.startMs + f.durMs);
        for (final p in _particles) {
          p.x += p.vx;
          p.y += p.vy;
          p.vy += 0.16;
          p.life -= p.decay;
        }
        _particles.removeWhere((p) => p.life <= 0);
        for (final pop in _popups) {
          pop.y -= pop.riseSpeed;
          pop.life -= pop.decay;
        }
        _popups.removeWhere((pop) => pop.life <= 0);
        dirty = true;
      }

      if (dirty && mounted) setState(() {});
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _banner?.dispose();
    super.dispose();
  }

  void _setupRound() {
    _grid = List.generate(_n, (_) => List<CellData?>.filled(_n, null));
    _score = 0;
    _displayScore = 0;
    _beatBestThisRound = _bestScore == 0;
    _combo = 0;
    _noClearStreak = 0;
    _combosEarned = 0;
    _reviveUsed = false;
    _gameOver = false;
    _stageWon = false;
    _introStartMs = _nowMs;
    _introProgress = 0.0;
    _flashes.clear();
    _particles.clear();
    _popups.clear();

    if (widget.mode == GameMode.trackGems) {
      _gemsTarget = (6 + _level * 2).clamp(8, 22);
      _gemsGot = 0;
      _seedTrackPattern(withGems: true, withIce: false);
    } else if (widget.mode == GameMode.trackIce) {
      _seedTrackPattern(withGems: false, withIce: true);
      _iceTotal = _countIce();
    } else if (widget.mode == GameMode.trackScore) {
      _scoreTarget = 4000 + (_level - 1) * 3500;
      _seedTrackPattern(withGems: false, withIce: false, sparse: true);
    } else if (widget.mode == GameMode.trackCombo) {
      _comboTarget = (3 + _level).clamp(4, 15);
      _seedTrackPattern(withGems: false, withIce: false, sparse: true);
    }

    _refillTray(ensureFit: true);
    SoundService.instance.play('sweep.wav');
  }

  void _seedTrackPattern({required bool withGems, required bool withIce, bool sparse = false}) {
    final pat = _level % 5;
    final pts = <List<int>>[];
    if (pat == 1) {
      pts.addAll([[2,3],[2,4],[3,2],[3,5],[4,2],[4,5],[5,3],[5,4]]);
    } else if (pat == 2) {
      for (int r = 1; r <= 6; r++) {
        pts.add([r, 2]);
        pts.add([r, 5]);
      }
    } else if (pat == 3) {
      pts.addAll([[1,1],[1,6],[6,1],[6,6],[3,3],[3,4],[4,3],[4,4]]);
    } else if (pat == 4) {
      for (int i = 1; i <= 6; i++) {
        pts.add([i, i]);
        if (i != 7 - i) pts.add([i, 7 - i]);
      }
    } else {
      for (int c = 1; c <= 6; c++) {
        pts.add([2, c]);
        pts.add([5, c]);
      }
    }
    final usePts = sparse ? pts.take(6).toList() : pts;
    final gemCnt = withGems ? min(usePts.length, max(4, (_gemsTarget * 0.6).ceil())) : 0;
    for (int i = 0; i < usePts.length; i++) {
      final col = _theme.blockColors[i % _theme.blockColors.length];
      _grid[usePts[i][0]][usePts[i][1]] = CellData(
        color: col,
        hasGem: i < gemCnt,
        iceLayers: withIce ? 1 : 0,
      );
    }
  }

  int _countIce() {
    int n = 0;
    for (final row in _grid) {
      for (final c in row) {
        if ((c?.iceLayers ?? 0) > 0) n++;
      }
    }
    return n;
  }

  int _boardGemCount() {
    int n = 0;
    for (final row in _grid) {
      for (final c in row) {
        if (c?.hasGem == true) n++;
      }
    }
    return n;
  }

  bool _canPlace(BlockPiece p, int sr, int sc) {
    for (final c in p.cells) {
      final r = sr + c[0];
      final col = sc + c[1];
      if (r < 0 || r >= _n || col < 0 || col >= _n) return false;
      if (_grid[r][col] != null) return false;
    }
    return true;
  }

  bool _fitsAnywhere(BlockPiece p) {
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (_canPlace(p, r, c)) return true;
      }
    }
    return false;
  }

  void _refillTray({bool ensureFit = false}) {
    final needGems = widget.mode == GameMode.trackGems && (_boardGemCount() + _gemsGot < _gemsTarget);
    final next = List<BlockPiece?>.filled(3, null);
    for (int i = 0; i < 3; i++) {
      BlockPiece? chosen;
      for (int tries = 0; tries < 24; tries++) {
        final cand = createRandomPiece(_rng, _theme, allowGem: needGems);
        if (!ensureFit || _fitsAnywhere(cand)) {
          chosen = cand;
          break;
        }
      }
      next[i] = chosen ?? BlockPiece(
        cells: const [[0, 0], [0, 1]],
        color: _theme.blockColors.first,
        gemIndex: needGems ? 0 : -1,
      );
    }
    if (!next.any((p) => p != null && _fitsAnywhere(p))) {
      for (int s = 0; s < 4; s++) {
        final cand = BlockPiece(
          cells: kBlockShapes[s].cells,
          color: _theme.blockColors.first,
          gemIndex: needGems ? 0 : -1,
        );
        if (_fitsAnywhere(cand)) {
          next[1] = cand;
          break;
        }
      }
    }
    _tray = next;
  }

  void _updateHover(Offset globalPos, BlockPiece piece) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(globalPos);
    final boardW = box.size.width;
    final boardH = box.size.height;
    final cell = boardW / _n;

    final tw = piece.cols * cell;
    final th = piece.rows * cell;
    final lift = _computeDynamicLift(local.dy, boardH, th);

    final exactC = (local.dx - tw / 2) / cell;
    final exactR = (local.dy - th / 2 - lift) / cell;

    int bestR = exactR.round();
    int bestC = exactC.round();
    bool valid = _canPlace(piece, bestR, bestC);

    // Super forgiving magnetic smart-snap (0.92 cell radius)
    if (!valid) {
      double bestDist = 0.92;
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
    _previewRows = {};
    _previewCols = {};

    if (valid) {
      final placed = <String>{};
      for (final c in piece.cells) {
        placed.add('${bestR + c[0]},${bestC + c[1]}');
      }
      for (int r = 0; r < _n; r++) {
        bool full = true;
        for (int c = 0; c < _n; c++) {
          if (_grid[r][c] == null && !placed.contains('$r,$c')) {
            full = false;
            break;
          }
        }
        if (full) _previewRows.add(r);
      }
      for (int c = 0; c < _n; c++) {
        bool full = true;
        for (int r = 0; r < _n; r++) {
          if (_grid[r][c] == null && !placed.contains('$r,$c')) {
            full = false;
            break;
          }
        }
        if (full) _previewCols.add(c);
      }
    }
  }

  void _placeAt(int slot, int sr, int sc) {
    final piece = _tray[slot];
    if (piece == null || !_canPlace(piece, sr, sc)) return;

    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    final boardW = box?.size.width ?? 320.0;
    final cell = boardW / _n;

    for (int i = 0; i < piece.cells.length; i++) {
      final r = sr + piece.cells[i][0];
      final c = sc + piece.cells[i][1];
      _grid[r][c] = CellData(
        color: piece.color,
        hasGem: piece.gemIndex == i,
        placedAtMs: _nowMs,
      );
    }
    _tray[slot] = null;

    final placePts = piece.cells.length * 10;
    int gained = placePts;
    final dropCx = (sc + piece.cols / 2.0) * cell;
    final dropCy = (sr + piece.rows / 2.0) * cell;

    SoundService.instance.play('place.wav');
    SoundService.instance.dropHaptic();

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
    bool iceCracked = false;
    bool boardEmpty = false;

    if (totalLines > 0) {
      _combo++;
      _noClearStreak = 0;
      if (_combo >= 2) _combosEarned++;

      final toClear = <String>{};
      for (final r in fullRows) {
        _flashes.add(ClearFlashFx(isRow: true, index: r, color: piece.color.base, startMs: _nowMs, durMs: 280));
        for (int c = 0; c < _n; c++) {
          toClear.add('$r,$c');
        }
      }
      for (final c in fullCols) {
        _flashes.add(ClearFlashFx(isRow: false, index: c, color: piece.color.base, startMs: _nowMs, durMs: 280));
        for (int r = 0; r < _n; r++) {
          toClear.add('$r,$c');
        }
      }

      for (final key in toClear) {
        final parts = key.split(',');
        final r = int.parse(parts[0]);
        final c = int.parse(parts[1]);
        final cellData = _grid[r][c];
        if (cellData == null) continue;
        _spawnSparks(c * cell + cell / 2, r * cell + cell / 2, piece.color.top, count: 6);
        if (cellData.iceLayers > 0) {
          // Crack ice layer first instead of removing block!
          _grid[r][c] = cellData.copyWith(iceLayers: cellData.iceLayers - 1, placedAtMs: _nowMs);
          iceCracked = true;
        } else {
          if (cellData.hasGem) gemsHit++;
          _grid[r][c] = null;
        }
      }

      if (iceCracked) {
        SoundService.instance.play('ice_crack.wav');
      }

      // EXPLOSIVE ARCADE SCORING: scales to +1,000, +5,000, +10,000 with x2..x10 multiplier!
      final baseLinePts = totalLines == 1
          ? 200
          : (totalLines == 2 ? 600 : (totalLines == 3 ? 1500 : 3000));
      final mult = _multiplier;
      int clearBonus = baseLinePts * mult;

      boardEmpty = _grid.every((row) => row.every((e) => e == null));
      if (boardEmpty) clearBonus += 10000 * mult;

      gained += clearBonus;

      // Determine Human Voice Announcer Tier & Praise Text
      String voiceTier;
      String praiseKey;
      Color praiseColor;
      double praiseSize;

      if (boardEmpty || clearBonus >= 4500 || totalLines >= 4 || _combo >= 6) {
        voiceTier = 'unbelievable';
        praiseKey = boardEmpty ? 'perfect_clear' : 'praise_unbelievable';
        praiseColor = const Color(0xFFE91E63);
        praiseSize = 35;
      } else if (clearBonus >= 2400 || totalLines == 3 || _combo == 5) {
        voiceTier = 'amazing';
        praiseKey = 'praise_amazing';
        praiseColor = const Color(0xFF9C27B0);
        praiseSize = 34;
      } else if (clearBonus >= 1200 || _combo == 4) {
        voiceTier = 'excellent';
        praiseKey = 'praise_excellent';
        praiseColor = const Color(0xFFFF6D00);
        praiseSize = 33;
      } else if (totalLines == 2 || _combo == 3) {
        voiceTier = 'great';
        praiseKey = 'praise_great';
        praiseColor = const Color(0xFFFF8F00);
        praiseSize = 32;
      } else if (_combo == 2) {
        voiceTier = 'very_good';
        praiseKey = 'praise_very_good';
        praiseColor = const Color(0xFF00BFA5);
        praiseSize = 31;
      } else {
        voiceTier = 'good';
        praiseKey = 'praise_good';
        praiseColor = const Color(0xFF00B894);
        praiseSize = 30;
      }

      // Dedicated Mega-Bonus Jackpot sound for huge +1,000+ or x5+ hits!
      if (clearBonus >= 1000 || mult >= 5 || boardEmpty) {
        SoundService.instance.play('mega_bonus.wav', vol: 0.95);
        SoundService.instance.megaHaptic();
      } else if (totalLines >= 2 || _combo >= 2) {
        SoundService.instance.play('clear_2.wav', vol: 0.80);
        SoundService.instance.clearHaptic();
      } else {
        SoundService.instance.play('clear_1.wav', vol: 0.78);
        SoundService.instance.clearHaptic();
      }

      // Play REAL Human Voice Announcer (AR or EN)!
      SoundService.instance.playVoice(voiceTier);

      final popX = boardW * 0.50;
      final popY = dropCy.clamp(boardW * 0.28, boardW * 0.68);
      final s = AppStrings.instance;

      _popups.add(CalloutPopup(
        x: popX,
        y: popY - 14,
        text: s.t(praiseKey),
        color: praiseColor,
        strokeColor: Colors.white,
        size: praiseSize,
        startMs: _nowMs,
        decay: 0.013,
        riseSpeed: 0.70,
      ));

      final bonusLabel = mult >= 2 ? '+$clearBonus  (x$mult!)' : '+$clearBonus';
      _popups.add(CalloutPopup(
        x: popX,
        y: popY + 26,
        text: bonusLabel,
        color: clearBonus >= 1000 ? const Color(0xFFFFB300) : const Color(0xFFFF7A18),
        strokeColor: Colors.white,
        size: clearBonus >= 1000 ? 31 : 27,
        startMs: _nowMs + 35,
        decay: 0.014,
        riseSpeed: 0.88,
      ));

      if (_combo >= 2) {
        _popups.add(CalloutPopup(
          x: popX,
          y: popY - 52,
          text: s.t('combo', {'n': '$_combo'}),
          color: const Color(0xFF1A6BF0),
          strokeColor: Colors.white,
          size: 23,
          startMs: _nowMs + 20,
          decay: 0.014,
          riseSpeed: 0.78,
        ));
      }
    } else {
      _popups.add(CalloutPopup(
        x: dropCx,
        y: dropCy,
        text: '+$placePts',
        color: _theme.scoreColor,
        strokeColor: Colors.white,
        size: 19,
        startMs: _nowMs,
        decay: 0.028,
        riseSpeed: 1.0,
      ));
      _noClearStreak++;
      if (_noClearStreak >= 4) _combo = 0;
    }

    if (gemsHit > 0 && widget.mode == GameMode.trackGems) {
      _gemsGot = min(_gemsTarget, _gemsGot + gemsHit);
    }

    _score += gained;
    if (_score > _bestScore) {
      final wasBelow = !_beatBestThisRound;
      _bestScore = _score;
      _beatBestThisRound = true;
      StorageService.instance.setBestScore(_bestScore);
      if (wasBelow) {
        _popups.add(CalloutPopup(
          x: boardW * 0.5,
          y: boardW * 0.16,
          text: AppStrings.instance.t('new_best'),
          color: const Color(0xFFFFB300),
          strokeColor: Colors.white,
          size: 25,
          startMs: _nowMs,
          decay: 0.012,
          riseSpeed: 0.50,
        ));
      }
    }

    // Classic auto-evolves BOTH board theme AND block design every 5,000 points or Perfect Clear!
    if (widget.mode == GameMode.classic) {
      final wave = (_score ~/ 5000) + 1;
      if (wave > _classicWave || boardEmpty) {
        _classicWave = max(_classicWave + 1, wave);
        _themeIdx = (_themeIdx + 1) % kBoardThemes.length;
        _blockStyleIdx = (_blockStyleIdx + 1) % BlockStyle.values.length;
        final newCol = _theme.blockColors.first;
        for (int r = 0; r < _n; r++) {
          for (int c = 0; c < _n; c++) {
            if (_grid[r][c] != null) {
              _grid[r][c] = _grid[r][c]!.copyWith(
                color: _theme.blockColors.length == 1
                    ? newCol
                    : _theme.blockColors[(r + c) % _theme.blockColors.length],
              );
            }
          }
        }
        SoundService.instance.play('sweep.wav');
      }
    }

    if (_tray.every((e) => e == null)) {
      _refillTray();
    }

    // Check Challenge Track Stage Completion!
    bool wonTrack = false;
    if (widget.mode == GameMode.trackGems && _gemsGot >= _gemsTarget) {
      wonTrack = true;
    } else if (widget.mode == GameMode.trackIce && _countIce() == 0 && _iceTotal > 0) {
      wonTrack = true;
    } else if (widget.mode == GameMode.trackScore && _score >= _scoreTarget) {
      wonTrack = true;
    } else if (widget.mode == GameMode.trackCombo && _combosEarned >= _comboTarget) {
      wonTrack = true;
    }

    if (wonTrack) {
      _stageWon = true;
      StorageService.instance.setTrackLevel(widget.mode.trackId, _level + 1);
      SoundService.instance.play('win.wav');
      SoundService.instance.playVoice('excellent');
      AdService.instance.maybeShowInterstitial();
      Future.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        setState(() {
          _level++;
          _themeIdx = (_level - 1) % kBoardThemes.length;
          _blockStyleIdx = (_blockStyleIdx + 1) % BlockStyle.values.length;
          _setupRound();
        });
      });
      return;
    }

    final left = _tray.whereType<BlockPiece>().toList();
    if (left.isNotEmpty && !left.any(_fitsAnywhere)) {
      _gameOver = true;
      SoundService.instance.play('gameover.wav');
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted) _showGameOverSheet();
      });
    }
  }

  void _spawnSparks(double x, double y, Color col, {int count = 6}) {
    const confetti = [
      Color(0xFFFFD426),
      Color(0xFFFF5252),
      Color(0xFF36C8FF),
      Color(0xFF42E66B),
      Colors.white,
    ];
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 1.6 + _rng.nextDouble() * 4.6;
      _particles.add(SparkParticle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 1.5,
        size: 5 + _rng.nextDouble() * 6,
        color: i == 0 ? col : confetti[_rng.nextInt(confetti.length)],
        decay: 0.026 + _rng.nextDouble() * 0.02,
      ));
    }
  }

  String _trackGoalText() {
    final s = AppStrings.instance;
    final stg = s.t('stage_badge', {'lv': '$_level'});
    switch (widget.mode) {
      case GameMode.trackGems:
        return '$stg  ◆ $_gemsGot/$_gemsTarget';
      case GameMode.trackIce:
        final broken = _iceTotal - _countIce();
        return '$stg  ❄ $broken/$_iceTotal';
      case GameMode.trackScore:
        return '$stg  ⚡ $_score/$_scoreTarget';
      case GameMode.trackCombo:
        return '$stg  🔥 $_combosEarned/$_comboTarget';
      case GameMode.classic:
        return '';
    }
  }

  void _showSettingsDialog() {
    SoundService.instance.play('click.wav');
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final s = AppStrings.instance;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(
              s.t('settings'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(SoundService.instance.isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded),
                    title: Text(SoundService.instance.isMuted ? s.t('sound_on') : s.t('sound_off')),
                    onTap: () async {
                      await SoundService.instance.toggleMute();
                      setDlg(() {});
                      if (mounted) setState(() {});
                    },
                  ),
                  ListTile(
                    leading: Icon(SoundService.instance.isVoiceEnabled
                        ? Icons.record_voice_over_rounded
                        : Icons.voice_over_off_rounded),
                    title: Text(SoundService.instance.isVoiceEnabled ? s.t('voice_off') : s.t('voice_on')),
                    onTap: () async {
                      await SoundService.instance.toggleVoice();
                      setDlg(() {});
                      if (mounted) setState(() {});
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.widgets_rounded),
                    title: Text(s.t('change_block_style', {'name': s.t('style_$_blockStyleIdx')})),
                    onTap: () async {
                      final next = (_blockStyleIdx + 1) % BlockStyle.values.length;
                      await StorageService.instance.setBlockStyleIndex(next);
                      SoundService.instance.play('click.wav');
                      setDlg(() {});
                      if (mounted) setState(() => _blockStyleIdx = next);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.palette_rounded),
                    title: Text(s.t('change_theme')),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _themeIdx = (_themeIdx + 1) % kBoardThemes.length);
                      SoundService.instance.play('click.wav');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.refresh_rounded),
                    title: Text(s.t('restart')),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _setupRound());
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.home_rounded),
                    title: Text(s.t('home')),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: kSupportedLanguages.map((lang) {
                      final selected = s.code == lang.code;
                      return ChoiceChip(
                        label: Text(
                          lang.nativeName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF1A6BF0),
                        onSelected: (_) async {
                          SoundService.instance.play('click.wav');
                          await s.setLanguage(lang.code);
                          setDlg(() {});
                          if (mounted) setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showGameOverSheet() {
    final s = AppStrings.instance;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text(
          s.t('game_over'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
        ),
        content: Text(
          '${s.t('score_label')}: $_score\n${s.t('best_label')}: $_bestScore',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.6),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (!_reviveUsed)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFA91B), foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context);
                AdService.instance.showRewarded(onEarned: () {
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
                  SoundService.instance.play('win.wav');
                });
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(s.t('revive_btn')),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF17C98A), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              setState(() => _setupRound());
            },
            child: Text(s.t('new_round')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.instance;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOut,
        color: _theme.bgColor,
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC107), size: 28),
                              const SizedBox(width: 6),
                              Text(
                                '$_bestScore',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFE6A100),
                                ),
                              ),
                            ],
                          ),
                          if (widget.mode.isTrack)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _theme.boardBg,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: _theme.boardBorder, width: 1.5),
                              ),
                              child: Text(
                                _trackGoalText(),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _theme.scoreColor),
                              ),
                            ),
                          IconButton(
                            onPressed: _showSettingsDialog,
                            icon: Icon(Icons.settings_rounded, color: _theme.iconColor, size: 28),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Huge Centered Rolling Score + Live Multiplier Badge
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      children: [
                        AnimatedScale(
                          scale: _combo >= 2 ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Text(
                            '${_displayScore.round()}',
                            style: TextStyle(
                              fontSize: 46,
                              fontWeight: FontWeight.w900,
                              color: _theme.scoreColor,
                              height: 1.0,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 24,
                          child: AnimatedOpacity(
                            opacity: _combo >= 2 ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 180),
                            child: Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF8F00), Color(0xFFFF2E63)],
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '🔥 ${s.t('combo', {'n': '$_combo'})} · x$_multiplier',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Crisp 8x8 Board
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _theme.boardBorder, width: 3.0),
                              boxShadow: const [
                                BoxShadow(color: Color(0x1C000000), blurRadius: 14, offset: Offset(0, 5)),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: CustomPaint(
                                key: _boardKey,
                                painter: ArcadeBoardPainter(
                                  grid: _grid,
                                  theme: _theme,
                                  blockStyle: _blockStyle,
                                  ghostPiece: (_dragSlot != null && _hoverValid) ? _tray[_dragSlot!] : null,
                                  ghostR: _hoverR ?? 0,
                                  ghostC: _hoverC ?? 0,
                                  previewRows: _previewRows,
                                  previewCols: _previewCols,
                                  flashes: _flashes,
                                  particles: _particles,
                                  popups: _popups,
                                  introProgress: _introProgress,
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

                  // Open 3-Piece Tray with ZERO-LAG instant 1:1 Pointer Tracking
                  SizedBox(
                    height: 120,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: List.generate(3, (idx) {
                          final piece = _tray[idx];
                          final dragging = _dragSlot == idx;
                          final unfit = piece != null && !_fitsAnywhere(piece);
                          return Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (ev) {
                                if (piece == null || _gameOver || _stageWon || _introProgress < 1.0) return;
                                SoundService.instance.play('pickup.wav');
                                SoundService.instance.tapHaptic();
                                setState(() {
                                  _dragSlot = idx;
                                  _dragStartMs = _nowMs;
                                  _dragPos = ev.position;
                                  _updateHover(ev.position, piece);
                                });
                              },
                              onPointerMove: (ev) {
                                if (_dragSlot != idx || piece == null) return;
                                // Instant 1:1 update in same frame — zero lag!
                                setState(() {
                                  _dragPos = ev.position;
                                  _updateHover(ev.position, piece);
                                });
                              },
                              onPointerUp: (_) {
                                if (_dragSlot != idx) return;
                                setState(() {
                                  if (_hoverValid && _hoverR != null && _hoverC != null) {
                                    _placeAt(idx, _hoverR!, _hoverC!);
                                  } else {
                                    SoundService.instance.play('return.wav', vol: 0.60);
                                  }
                                  _dragSlot = null;
                                  _dragPos = null;
                                  _hoverValid = false;
                                  _previewRows = {};
                                  _previewCols = {};
                                });
                              },
                              onPointerCancel: (_) {
                                if (_dragSlot != idx) return;
                                setState(() {
                                  _dragSlot = null;
                                  _dragPos = null;
                                  _hoverValid = false;
                                  _previewRows = {};
                                  _previewCols = {};
                                });
                              },
                              child: Opacity(
                                opacity: dragging ? 0.0 : (unfit ? 0.35 : 1.0),
                                child: piece == null
                                    ? const SizedBox.expand()
                                    : CustomPaint(
                                        painter: TrayPiecePainter(
                                          piece: piece,
                                          blockStyle: _blockStyle,
                                          maxTile: 22,
                                        ),
                                        child: const SizedBox.expand(),
                                      ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  if (_bannerReady && _banner != null)
                    SizedBox(
                      width: _banner!.size.width.toDouble(),
                      height: _banner!.size.height.toDouble(),
                      child: AdWidget(ad: _banner!),
                    )
                  else
                    const SizedBox(height: 10),
                ],
              ),

              // Floating Dragged Piece: 1:1 instant position + Smart Dynamic Lift!
              if (_dragSlot != null && _dragPos != null && _tray[_dragSlot!] != null)
                Builder(
                  builder: (_) {
                    final piece = _tray[_dragSlot!]!;
                    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
                    final boardW = box?.size.width ?? 320.0;
                    final boardH = box?.size.height ?? 320.0;
                    final cell = boardW / _n;
                    final localY = box != null ? box.globalToLocal(_dragPos!).dy : 0.0;

                    final w = piece.cols * cell + 8;
                    final h = piece.rows * cell + 8;
                    final lift = _computeDynamicLift(localY, boardH, piece.rows * cell);

                    final age = (_nowMs - _dragStartMs).clamp(0.0, 95.0);
                    final scale = Curves.easeOutCubic.transform(age / 95.0) * 0.38 + 0.62;

                    return Positioned(
                      left: _dragPos!.dx - w / 2,
                      top: _dragPos!.dy - h / 2 - lift,
                      child: IgnorePointer(
                        child: Transform.scale(
                          scale: scale,
                          child: SizedBox(
                            width: w,
                            height: h,
                            child: CustomPaint(
                              painter: TrayPiecePainter(
                                piece: piece,
                                blockStyle: _blockStyle,
                                maxTile: cell,
                              ),
                            ),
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
