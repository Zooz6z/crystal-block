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
  // Clear breathing room between user's finger and bottom edge of dragged piece!
  static const double _fingerClearancePx = 96.0;

  final Random _rng = Random();
  final GlobalKey _boardKey = GlobalKey();
  late Ticker _ticker;
  double _nowMs = 0;

  late int _level;
  int _themeIdx = 0;
  int _classicWave = 1;
  int _score = 0;
  double _displayScore = 0;
  int _bestScore = 0;
  bool _beatBestThisRound = false;
  int _combo = 0;
  int _noClearStreak = 0;
  int _gemsTarget = 8;
  int _gemsGot = 0;
  bool _reviveUsed = false;
  bool _gameOver = false;
  bool _stageWon = false;

  double _introStartMs = 0;
  double _introProgress = 0.0;

  late List<List<CellData?>> _grid;
  List<BlockPiece?> _tray = [null, null, null];

  // Silky-smooth interpolated drag state
  int? _dragSlot;
  Offset? _targetDragPos;
  Offset? _visualDragPos;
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

  @override
  void initState() {
    super.initState();
    _level = widget.initialLevel;
    _themeIdx = widget.mode == GameMode.adventure ? (_level - 1) % kBoardThemes.length : 0;
    _bestScore = StorageService.instance.bestScore;
    _setupRound();

    _banner = AdService.instance.createBanner(onLoaded: () {
      if (mounted) setState(() => _bannerReady = true);
    });

    _ticker = createTicker((elapsed) {
      _nowMs = elapsed.inMilliseconds.toDouble();
      bool dirty = false;

      if (_introProgress < 1.0) {
        _introProgress = ((_nowMs - _introStartMs) / 500.0).clamp(0.0, 1.0);
        dirty = true;
      }

      // Smooth rolling score animation
      if ((_score - _displayScore).abs() > 0.4) {
        _displayScore += (_score - _displayScore) * 0.22;
        if ((_score - _displayScore).abs() <= 0.6) {
          _displayScore = _score.toDouble();
        }
        dirty = true;
      }

      // Silky 120Hz spring-interpolated drag tracking + subtle magnetic pull toward snapped cell
      if (_dragSlot != null && _targetDragPos != null && _visualDragPos != null) {
        Offset goal = _targetDragPos!;
        final piece = _tray[_dragSlot!];
        if (piece != null && _hoverValid && _hoverR != null && _hoverC != null) {
          final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
          if (box != null) {
            final cell = box.size.width / _n;
            final th = piece.rows * cell;
            final lift = th * 0.5 + _fingerClearancePx;
            final snapCenterLocal = Offset(
              (_hoverC! + piece.cols / 2.0) * cell,
              (_hoverR! + piece.rows / 2.0) * cell,
            );
            final snapFingerGlobal = box.localToGlobal(snapCenterLocal) + Offset(0, lift);
            // Gentle 26% magnetic blend so placement feels silky & effortless
            goal = Offset.lerp(goal, snapFingerGlobal, 0.26)!;
          }
        }
        final next = Offset.lerp(_visualDragPos!, goal, 0.48)!;
        if ((next - _visualDragPos!).distanceSquared > 0.04 || (_nowMs - _dragStartMs) < 160) {
          _visualDragPos = next;
          dirty = true;
        }
      }

      // Animate placed cell landing pops
      for (int r = 0; r < _n; r++) {
        for (int c = 0; c < _n; c++) {
          final d = _grid[r][c];
          if (d != null && (_nowMs - d.placedAtMs) < 180) {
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
    _reviveUsed = false;
    _gameOver = false;
    _stageWon = false;
    _introStartMs = _nowMs;
    _introProgress = 0.0;
    _flashes.clear();
    _particles.clear();
    _popups.clear();

    if (widget.mode == GameMode.adventure) {
      _gemsTarget = (6 + _level * 2).clamp(8, 16);
      _gemsGot = 0;
      _seedAdventureGems();
    }
    _refillTray(ensureFit: true);
    SoundService.instance.play('sweep.wav');
  }

  void _seedAdventureGems() {
    final pat = _level % 4;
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
    } else {
      for (int i = 1; i <= 6; i++) {
        pts.add([i, i]);
      }
    }
    final gemCnt = min(pts.length, max(4, (_gemsTarget * 0.6).ceil()));
    for (int i = 0; i < pts.length; i++) {
      final col = _theme.blockColors[i % _theme.blockColors.length];
      _grid[pts[i][0]][pts[i][1]] = CellData(color: col, hasGem: i < gemCnt);
    }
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

  int _boardGemCount() {
    int n = 0;
    for (final row in _grid) {
      for (final c in row) {
        if (c?.hasGem == true) n++;
      }
    }
    return n;
  }

  void _refillTray({bool ensureFit = false}) {
    final needGems = widget.mode == GameMode.adventure && (_boardGemCount() + _gemsGot < _gemsTarget);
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
    final cell = box.size.width / _n;

    final tw = piece.cols * cell;
    final th = piece.rows * cell;
    // Exact same finger clearance used by the floating piece!
    final lift = th * 0.5 + _fingerClearancePx;

    final exactC = (local.dx - tw / 2) / cell;
    final exactR = (local.dy - th / 2 - lift) / cell;

    int bestR = exactR.round();
    int bestC = exactC.round();
    bool valid = _canPlace(piece, bestR, bestC);

    // Forgiving smart magnetic snap radius (0.85 cells)
    if (!valid) {
      double bestDist = 0.85;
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

    // Generous placement score + crisp floating +points at drop spot
    final placePts = piece.cells.length * 2;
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
    bool boardEmpty = false;

    if (totalLines > 0) {
      _combo++;
      _noClearStreak = 0;

      for (final r in fullRows) {
        _flashes.add(ClearFlashFx(isRow: true, index: r, color: piece.color.base, startMs: _nowMs, durMs: 280));
        for (int c = 0; c < _n; c++) {
          if (_grid[r][c]?.hasGem == true) gemsHit++;
          _spawnSparks(c * cell + cell / 2, r * cell + cell / 2, piece.color.top, count: 6);
          _grid[r][c] = null;
        }
      }
      for (final c in fullCols) {
        _flashes.add(ClearFlashFx(isRow: false, index: c, color: piece.color.base, startMs: _nowMs, durMs: 280));
        for (int r = 0; r < _n; r++) {
          if (_grid[r][c]?.hasGem == true) gemsHit++;
          _spawnSparks(c * cell + cell / 2, r * cell + cell / 2, piece.color.top, count: 6);
          _grid[r][c] = null;
        }
      }

      // Generous juicy bonus scaling!
      final lineBonus = totalLines == 1
          ? 60
          : (totalLines == 2 ? 180 : (totalLines == 3 ? 360 : 600));
      final comboBonus = _combo >= 2 ? _combo * 50 : 0;
      int clearBonus = lineBonus + comboBonus;

      boardEmpty = _grid.every((row) => row.every((e) => e == null));
      if (boardEmpty) clearBonus += 1000;

      gained += clearBonus;

      if (boardEmpty || totalLines >= 3 || _combo >= 4) {
        SoundService.instance.play('clear_mega.wav');
        SoundService.instance.megaHaptic();
      } else if (totalLines == 2 || _combo >= 2) {
        SoundService.instance.play('clear_2.wav');
        SoundService.instance.clearHaptic();
      } else {
        SoundService.instance.play('clear_1.wav');
        SoundService.instance.clearHaptic();
      }

      // Big colorful arcade praise word!
      String praiseWord;
      Color praiseColor;
      double praiseSize;
      if (boardEmpty) {
        praiseWord = AppStrings.instance.t('perfect_clear');
        praiseColor = const Color(0xFFFFB300);
        praiseSize = 36;
      } else if (totalLines >= 4 || _combo >= 5) {
        praiseWord = 'UNBELIEVABLE!';
        praiseColor = const Color(0xFFE91E63);
        praiseSize = 36;
      } else if (totalLines == 3 || _combo >= 3) {
        praiseWord = 'AMAZING!';
        praiseColor = const Color(0xFF9C27B0);
        praiseSize = 35;
      } else if (totalLines == 2 || _combo == 2) {
        praiseWord = 'GREAT!';
        praiseColor = const Color(0xFFFF7010);
        praiseSize = 34;
      } else {
        praiseWord = 'GOOD!';
        praiseColor = const Color(0xFF00B894);
        praiseSize = 32;
      }

      // Center popup around cleared area
      final popX = boardW * 0.50;
      final popY = dropCy.clamp(boardW * 0.28, boardW * 0.68);

      _popups.add(CalloutPopup(
        x: popX,
        y: popY - 12,
        text: praiseWord,
        color: praiseColor,
        strokeColor: Colors.white,
        size: praiseSize,
        startMs: _nowMs,
        decay: 0.014,
        riseSpeed: 0.72,
      ));

      _popups.add(CalloutPopup(
        x: popX,
        y: popY + 26,
        text: '+$clearBonus',
        color: const Color(0xFFFF8F00),
        strokeColor: Colors.white,
        size: 30,
        startMs: _nowMs + 40,
        decay: 0.015,
        riseSpeed: 0.90,
      ));

      if (_combo >= 2) {
        _popups.add(CalloutPopup(
          x: popX,
          y: popY - 48,
          text: AppStrings.instance.t('combo', {'n': '$_combo'}),
          color: const Color(0xFF1A6BF0),
          strokeColor: Colors.white,
          size: 24,
          startMs: _nowMs + 20,
          decay: 0.015,
          riseSpeed: 0.80,
        ));
      }
    } else {
      // Show subtle crisp placement points right where the piece landed
      _popups.add(CalloutPopup(
        x: dropCx,
        y: dropCy,
        text: '+$placePts',
        color: _theme.scoreColor,
        strokeColor: Colors.white,
        size: 20,
        startMs: _nowMs,
        decay: 0.028,
        riseSpeed: 1.0,
      ));
      _noClearStreak++;
      // Forgiving 4-move combo window so combos stay alive longer!
      if (_noClearStreak >= 4) _combo = 0;
    }

    if (gemsHit > 0 && widget.mode == GameMode.adventure) {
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
          y: boardW * 0.18,
          text: AppStrings.instance.t('new_best'),
          color: const Color(0xFFFFB300),
          strokeColor: Colors.white,
          size: 26,
          startMs: _nowMs,
          decay: 0.013,
          riseSpeed: 0.55,
        ));
      }
    }

    // Classic auto-changes theme smoothly every 600 points or full board clear
    if (widget.mode == GameMode.classic) {
      final wave = (_score ~/ 600) + 1;
      if (wave > _classicWave || boardEmpty) {
        _classicWave = max(_classicWave + 1, wave);
        _themeIdx = (_themeIdx + 1) % kBoardThemes.length;
        final newCol = _theme.blockColors.first;
        for (int r = 0; r < _n; r++) {
          for (int c = 0; c < _n; c++) {
            if (_grid[r][c] != null) {
              _grid[r][c] = CellData(
                color: _theme.blockColors.length == 1
                    ? newCol
                    : _theme.blockColors[(r + c) % _theme.blockColors.length],
                hasGem: _grid[r][c]!.hasGem,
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

    if (widget.mode == GameMode.adventure && _gemsGot >= _gemsTarget) {
      _stageWon = true;
      StorageService.instance.setAdventureLevel(_level + 1);
      SoundService.instance.play('win.wav');
      AdService.instance.maybeShowInterstitial();
      Future.delayed(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        setState(() {
          _level++;
          _themeIdx = (_level - 1) % kBoardThemes.length;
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

  void _spawnSparks(double x, double y, Color col, {int count = 5}) {
    const confetti = [
      Color(0xFFFFD426),
      Color(0xFFFF5252),
      Color(0xFF36C8FF),
      Color(0xFF42E66B),
      Colors.white,
    ];
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 1.6 + _rng.nextDouble() * 4.4;
      _particles.add(SparkParticle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 1.5,
        size: 5 + _rng.nextDouble() * 6,
        color: i == 0 ? col : confetti[_rng.nextInt(confetti.length)],
        decay: 0.028 + _rng.nextDouble() * 0.02,
      ));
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
                    leading: const Icon(Icons.palette_rounded),
                    title: Text(s.t('change_theme')),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _themeIdx = (_themeIdx + 1) % kBoardThemes.length;
                      });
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
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.language_rounded, size: 18),
                        const SizedBox(width: 6),
                        Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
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
                  // Minimal Header (Crown + Best | Adventure Pill | Settings Gear)
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC107), size: 30),
                              const SizedBox(width: 6),
                              Text(
                                '$_bestScore',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFE6A100),
                                ),
                              ),
                            ],
                          ),
                          if (widget.mode == GameMode.adventure)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _theme.boardBg,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: _theme.boardBorder, width: 1.5),
                              ),
                              child: Text(
                                '${s.t('stage_badge', {'lv': '$_level'})}  ◆ $_gemsGot/$_gemsTarget',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _theme.scoreColor),
                              ),
                            ),
                          IconButton(
                            onPressed: _showSettingsDialog,
                            icon: Icon(Icons.settings_rounded, color: _theme.iconColor, size: 30),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Huge Centered Rolling Score + Live Combo Streak Badge
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      children: [
                        AnimatedScale(
                          scale: _combo >= 2 ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 160),
                          child: Text(
                            '${_displayScore.round()}',
                            style: TextStyle(
                              fontSize: 48,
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
                            duration: const Duration(milliseconds: 200),
                            child: Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF8F00), Color(0xFFFF3D57)],
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '🔥 ${s.t('combo', {'n': '$_combo'})}',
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
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _theme.boardBorder, width: 3.0),
                              boxShadow: const [
                                BoxShadow(color: Color(0x18000000), blurRadius: 12, offset: Offset(0, 4)),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: CustomPaint(
                                key: _boardKey,
                                painter: ArcadeBoardPainter(
                                  grid: _grid,
                                  theme: _theme,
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

                  // Open 3-Piece Tray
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
                                  _targetDragPos = ev.position;
                                  _visualDragPos = ev.position;
                                  _updateHover(ev.position, piece);
                                });
                              },
                              onPointerMove: (ev) {
                                if (_dragSlot != idx || piece == null) return;
                                _targetDragPos = ev.position;
                                _updateHover(ev.position, piece);
                              },
                              onPointerUp: (_) {
                                if (_dragSlot != idx) return;
                                setState(() {
                                  if (_hoverValid && _hoverR != null && _hoverC != null) {
                                    _placeAt(idx, _hoverR!, _hoverC!);
                                  } else {
                                    SoundService.instance.play('return.wav', vol: 0.65);
                                  }
                                  _dragSlot = null;
                                  _targetDragPos = null;
                                  _visualDragPos = null;
                                  _hoverValid = false;
                                  _previewRows = {};
                                  _previewCols = {};
                                });
                              },
                              onPointerCancel: (_) {
                                if (_dragSlot != idx) return;
                                setState(() {
                                  _dragSlot = null;
                                  _targetDragPos = null;
                                  _visualDragPos = null;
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
                                        painter: TrayPiecePainter(piece: piece, maxTile: 22),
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

              // Floating Dragged Piece with generous 96px finger clearance + smooth pickup scale!
              if (_dragSlot != null && _visualDragPos != null && _tray[_dragSlot!] != null)
                Builder(
                  builder: (_) {
                    final piece = _tray[_dragSlot!]!;
                    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
                    final cell = (box?.size.width ?? 320.0) / _n;
                    final w = piece.cols * cell + 8;
                    final h = piece.rows * cell + 8;
                    final lift = (piece.rows * cell) * 0.5 + _fingerClearancePx;
                    final age = (_nowMs - _dragStartMs).clamp(0.0, 120.0);
                    final scale = Curves.easeOutBack.transform(age / 120.0) * 0.42 + 0.58;

                    return Positioned(
                      left: _visualDragPos!.dx - w / 2,
                      top: _visualDragPos!.dy - h / 2 - lift,
                      child: IgnorePointer(
                        child: Transform.scale(
                          scale: scale,
                          child: SizedBox(
                            width: w,
                            height: h,
                            child: CustomPaint(
                              painter: TrayPiecePainter(piece: piece, maxTile: cell),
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
