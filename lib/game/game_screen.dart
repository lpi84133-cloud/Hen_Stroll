import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/insight.dart';
import '../app_assets.dart';

enum ObstacleKind { fence, hay, crate, barrel, rock }

enum PickupKind { coin, egg, goldenEgg, rainbowEgg }

class _Obstacle {
  _Obstacle(this.kind, this.x, this.heightFactor, this.widthFactor);
  final ObstacleKind kind;
  double x;
  final double heightFactor;
  final double widthFactor;
  bool hit = false;
}

class _Pickup {
  _Pickup(this.kind, this.x, this.alt);
  final PickupKind kind;
  double x;
  final double alt;
  bool taken = false;
}

// ─── Repaint notifier ────────────────────────────────────────────────────────
class _Repaint extends ChangeNotifier {
  void tick() => notifyListeners();
}

// ─── Widget ──────────────────────────────────────────────────────────────────
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final _repaint = _Repaint();
  Ticker? _ticker;
  final _rng = math.Random();

  final Map<String, ui.Image> _images = {};
  bool _ready = false;

  Size _size = Size.zero;

  // ── Game state ──────────────────────────────────────────────────────────
  bool _running = false;
  bool _gameOver = false;
  Duration _lastTick = Duration.zero;

  double _groundY = 0;
  double _chickenAlt = 0;
  double _chickenVel = 0;
  int _jumpsUsed = 0;

  double _distance = 0;
  int _coins = 0;
  int _eggs = 0;
  int _score = 0;
  int _best = 0;
  int _lives = 3;

  double _invincible = 0;
  bool _hitFlash = false;   // true only after a real hit — controls blinking
  double _slowTimer = 0;
  double _farmerLunge = 0;

  double _spawnTimer = 0;
  double _runCycle = 0;

  final List<_Obstacle> _obstacles = [];
  final List<_Pickup> _pickups = [];

  // ── Init ────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    Insight.screen('game');
    _loadEverything();
  }

  Future<void> _loadEverything() async {
    final prefs = await SharedPreferences.getInstance();
    _best = prefs.getInt('best_score') ?? 0;
    for (final path in A.preload) {
      try {
        _images[path] = await _loadImage(path);
      } catch (_) {}
    }
    if (!mounted) return;
    _startRun();
    setState(() => _ready = true);
    _ticker = createTicker(_onTick)..start();
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  // ── Run lifecycle ────────────────────────────────────────────────────────
  void _startRun() {
    _obstacles.clear();
    _pickups.clear();
    _chickenAlt = 0;
    _chickenVel = 0;
    _jumpsUsed = 0;
    _distance = 0;
    _coins = 0;
    _eggs = 0;
    _score = 0;
    _lives = 3;
    _invincible = 4.0;    // 4 s protection so first obstacle never hits immediately
    _hitFlash = false;    // no blinking at start — chicken runs normally
    _slowTimer = 0;
    _farmerLunge = 0;
    _spawnTimer = 3.5;    // first obstacle appears after 3.5 s
    _gameOver = false;
    _running = true;
    _lastTick = Duration.zero; // reset tick so first frame doesn't carry stale dt
  }

  void _restart() {
    Insight.event('game_retry');
    _startRun();
    setState(() {});
  }

  // ── Tick ─────────────────────────────────────────────────────────────────
  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) { _lastTick = elapsed; return; }
    double dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt > 0.05) dt = 0.05;

    if (_running) _update(dt);
    _repaint.tick();
  }

  double get _speedMul => 1.0 + math.min(_distance / 500.0, 1.4);

  void _update(double dt) {
    _runCycle += dt * 9;

    final slowFactor = _slowTimer > 0 ? 0.5 : 1.0;
    if (_slowTimer > 0) _slowTimer -= dt;
    if (_slowTimer < 0) _slowTimer = 0;

    final worldSpeed = _size.width * 0.38 * _speedMul * slowFactor;

    _distance += worldSpeed * dt / (_size.width * 0.10);

    // ── Jump physics ───────────────────────────────────────────────────────
    if (_chickenAlt > 0 || _chickenVel != 0) {
      final jumpH = _size.height * 0.28;
      const jumpT = 0.90;
      final g = 8 * jumpH / (jumpT * jumpT);
      _chickenAlt += _chickenVel * dt;
      _chickenVel -= g * dt;
      if (_chickenAlt <= 0) {
        _chickenAlt = 0;
        _chickenVel = 0;
        _jumpsUsed = 0;
      }
    }

    if (_invincible > 0) {
      _invincible -= dt;
      if (_invincible <= 0) { _invincible = 0; _hitFlash = false; }
    }
    if (_farmerLunge > 0) { _farmerLunge -= dt * 0.5; if (_farmerLunge < 0) _farmerLunge = 0; }

    // ── Move objects ───────────────────────────────────────────────────────
    for (final o in _obstacles) { o.x -= worldSpeed * dt; }
    for (final p in _pickups)   { p.x -= worldSpeed * dt; }
    _obstacles.removeWhere((o) => o.x < -_size.width * 0.4);
    _pickups.removeWhere((p) => p.x < -_size.width * 0.4);

    // ── Spawn ──────────────────────────────────────────────────────────────
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawn();
      final base = 1.8 - math.min(_distance / 600.0, 0.7);
      _spawnTimer = base + _rng.nextDouble() * 0.6;
    }

    _checkCollisions();

    _score = _coins * 10 + _eggs * 30 + _distance.floor();
  }

  // ── Spawn objects ─────────────────────────────────────────────────────────
  void _spawn() {
    final w = _size.width;
    final spawnX = w + w * 0.15;

    if (_rng.nextDouble() < 0.65) {
      // Obstacle
      final kind = ObstacleKind.values[_rng.nextInt(ObstacleKind.values.length)];
      final (hf, wf) = switch (kind) {
        ObstacleKind.fence  => (0.19, 0.24),
        ObstacleKind.hay    => (0.18, 0.22),
        ObstacleKind.crate  => (0.17, 0.19),
        ObstacleKind.barrel => (0.19, 0.17),
        ObstacleKind.rock   => (0.16, 0.16),
      };
      _obstacles.add(_Obstacle(kind, spawnX, hf, wf));

      // Reward above obstacle
      if (_rng.nextDouble() < 0.5) {
        _pickups.add(_Pickup(_rewardRoll(), spawnX, _size.height * 0.26));
      }
    } else {
      // Line of pickups
      final count = 3 + _rng.nextInt(4);
      final gap = w * 0.10;
      final arc = _rng.nextBool();
      for (int i = 0; i < count; i++) {
        final alt = arc
            ? _size.height * (0.14 + 0.12 * math.sin(i / count * math.pi))
            : _size.height * 0.025;
        _pickups.add(_Pickup(_rewardRoll(), spawnX + gap * i, alt));
      }
    }
  }

  PickupKind _rewardRoll() {
    final r = _rng.nextDouble();
    if (r < 0.65) return PickupKind.coin;
    if (r < 0.88) return PickupKind.egg;
    if (r < 0.97) return PickupKind.goldenEgg;
    return PickupKind.rainbowEgg;
  }

  // ── Collision ─────────────────────────────────────────────────────────────
  void _checkCollisions() {
    final chicken = _chickenRect();

    for (final p in _pickups) {
      if (p.taken) continue;
      if (_pickupRect(p).overlaps(chicken)) {
        p.taken = true;
        switch (p.kind) {
          case PickupKind.coin:       _coins += 1;
          case PickupKind.egg:        _eggs  += 1;
          case PickupKind.goldenEgg:  _eggs  += 1; _score += 100;
          case PickupKind.rainbowEgg: _eggs  += 1; _score += 250;
        }
      }
    }
    _pickups.removeWhere((p) => p.taken);

    if (_invincible <= 0) {
      for (final o in _obstacles) {
        if (o.hit) continue;
        if (_obstacleRect(o).overlaps(chicken)) {
          o.hit = true;
          _onHit();
          break;
        }
      }
    }
  }

  void _onHit() {
    _lives -= 1;
    _invincible = 1.4;
    _hitFlash = true;     // start blinking only after a real hit
    _slowTimer = 0.7;
    _farmerLunge = 1.0;
    if (_lives <= 0) _endRun();
  }

  Future<void> _endRun() async {
    _running = false;
    _gameOver = true;
    if (mounted) setState(() {});
    Insight.event('game_over');
    Insight.tag('game_score', '$_score');
    Insight.tag('game_distance', '${_distance.floor()}');
    if (_score > _best) {
      _best = _score;
      Insight.event('game_new_best');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('best_score', _best);
      if (mounted) setState(() {});
    }
  }

  // ── Geometry ──────────────────────────────────────────────────────────────
  Rect _chickenRect() {
    final ch = _size.height * 0.13;
    final cw = ch * 1.0;
    final cx = _size.width * 0.24;
    final feetY = _groundY - _chickenAlt;
    return Rect.fromLTWH(cx - cw * 0.5, feetY - ch, cw, ch).deflate(cw * 0.15);
  }

  Rect _obstacleRect(_Obstacle o) {
    final oh = _size.height * o.heightFactor;
    final ow = _size.width * o.widthFactor;
    // Obstacle sprites are 1024×1024 square images drawn with _drawFitBottom.
    // The actual rendered side is min(ow, oh) — use that for the hitbox so
    // it matches the visible sprite exactly, not the invisible bounding box.
    final side = math.min(ow, oh);
    final shrink = side * 0.12;
    return Rect.fromLTWH(
      o.x - side / 2 + shrink,
      _groundY - side + shrink,
      side - shrink * 2,
      side - shrink * 2,
    );
  }

  Rect _pickupRect(_Pickup p) {
    final s = _size.height * 0.065;
    return Rect.fromCenter(
        center: Offset(p.x, _groundY - p.alt - s * 0.5), width: s, height: s);
  }

  // ── Input ─────────────────────────────────────────────────────────────────
  void _jump() {
    if (!_running) return;
    if (_jumpsUsed < 2) {
      final jumpH = _size.height * 0.28;
      const jumpT = 0.90;
      _chickenVel = 4 * jumpH / jumpT;
      _jumpsUsed += 1;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _repaint.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        backgroundColor: Color(0xFF87CEEB),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          _size = Size(constraints.maxWidth, constraints.maxHeight);
          _groundY = _size.height * 0.64;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _jump(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _GamePainter(this, repaint: _repaint)),
                _buildHud(),
                _buildTapHint(),
                if (_gameOver) _buildGameOver(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── HUD ───────────────────────────────────────────────────────────────────
  Widget _buildTapHint() => AnimatedBuilder(
        animation: _repaint,
        builder: (context, _) {
          final show = _running && _distance < 5;
          return IgnorePointer(
            child: AnimatedOpacity(
              opacity: show ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Align(
                alignment: const Alignment(0, 0.1),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'Tap to jump  •  Double tap for double jump',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _buildHud() => SafeArea(
        child: AnimatedBuilder(
          animation: _repaint,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _hudChip('Score', '$_score'),
                    Row(
                      children: List.generate(3, (i) {
                        final full = i < _lives;
                        return Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // White outline for contrast on any background
                              Icon(Icons.favorite,
                                  size: 36,
                                  color: Colors.white.withValues(alpha: 0.9)),
                              Icon(
                                full ? Icons.favorite : Icons.favorite_border,
                                size: 30,
                                color: full
                                    ? const Color(0xFFE53935)
                                    : Colors.white38,
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    _hudChip('Best', '$_best'),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _statPill(Icons.social_distance_rounded,
                        '${_distance.floor()} m'),
                    const SizedBox(width: 8),
                    _statPill(Icons.monetization_on_rounded, '$_coins',
                        color: const Color(0xFFFFC107)),
                    const SizedBox(width: 8),
                    _statPill(Icons.egg_rounded, '$_eggs'),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

  Widget _hudChip(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Column(children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900)),
        ]),
      );

  Widget _statPill(IconData icon, String value, {Color? color}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: color ?? Colors.white),
          const SizedBox(width: 5),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
        ]),
      );

  // ── Game Over overlay ──────────────────────────────────────────────────────
  Widget _buildGameOver() => Container(
        color: Colors.black.withValues(alpha: 0.60),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 28),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFF6A21A), width: 3),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black38, blurRadius: 20, offset: Offset(0, 6))
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Caught! 🐔',
                  style: TextStyle(
                      color: Color(0xFF5A3A12),
                      fontSize: 28,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              const Text('The farmer got you',
                  style:
                      TextStyle(color: Color(0xFF8A6A3A), fontSize: 14)),
              const Divider(height: 24, color: Color(0xFFE8C87A)),
              _resultRow('Score', '$_score'),
              _resultRow('Distance', '${_distance.floor()} m'),
              _resultRow('Coins', '$_coins'),
              _resultRow('Eggs', '$_eggs'),
              _resultRow('Best', '$_best'),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _restart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF6A21A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5A3A12),
                      side: const BorderSide(
                          color: Color(0xFFF6A21A), width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Menu',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      );

  Widget _resultRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: Color(0xFF8A6A3A),
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
            Text(value,
                style: const TextStyle(
                    color: Color(0xFF5A3A12),
                    fontSize: 17,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

// ─── Painter ─────────────────────────────────────────────────────────────────
class _GamePainter extends CustomPainter {
  _GamePainter(this.g, {required Listenable repaint}) : super(repaint: repaint);
  final _GameScreenState g;

  ui.Image? img(String p) => g._images[p];

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);
    _drawGround(canvas, size);
    for (final p in g._pickups) { _drawPickup(canvas, p); }
    for (final o in g._obstacles) { _drawObstacle(canvas, o); }
    _drawFarmer(canvas, size);
    _drawChicken(canvas, size);
  }

  // ── Static background (no scroll, no transition) ──────────────────────────
  void _drawBackground(Canvas canvas, Size size) {
    final image = img(A.bg1);
    if (image == null) {
      canvas.drawRect(
          Offset.zero & size, Paint()..color = const Color(0xFF87CEEB));
      return;
    }
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final scale = math.max(size.width / iw, size.height / ih);
    final dw = iw * scale;
    final dh = ih * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, ih),
      Rect.fromLTWH(
          (size.width - dw) / 2, (size.height - dh) / 2, dw, dh),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  // ── Ground / running surface ───────────────────────────────────────────────
  void _drawGround(Canvas canvas, Size size) {
    final gy = g._groundY;
    final groundH = size.height * 0.09;
    final image = img(A.dirt);

    if (image == null) {
      // Fallback: solid earth strip
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFC8A05A), const Color(0xFF8B5E3C)],
        ).createShader(Rect.fromLTWH(0, gy, size.width, groundH));
      canvas.drawRect(Rect.fromLTWH(0, gy, size.width, groundH), paint);
      return;
    }

    // Tile the dirt platform horizontally along the ground line.
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final tileH = groundH * 1.4;
    final tileW = iw / ih * tileH;
    final tileY = gy - tileH * 0.18; // slightly overlap background

    for (double x = 0; x < size.width; x += tileW) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, iw, ih),
        Rect.fromLTWH(x, tileY, tileW, tileH),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }

  // ── Obstacle ───────────────────────────────────────────────────────────────
  void _drawObstacle(Canvas canvas, _Obstacle o) {
    final asset = switch (o.kind) {
      ObstacleKind.fence  => A.farmFence,
      ObstacleKind.hay    => A.hayBale,
      ObstacleKind.crate  => A.woodenCrate,
      ObstacleKind.barrel => A.woodenBarrel,
      ObstacleKind.rock   => A.grayRock,
    };
    final image = img(asset);
    if (image == null) return;
    final oh = g._size.height * o.heightFactor;
    final ow = g._size.width * o.widthFactor;
    _drawFitBottom(
        canvas, image, Rect.fromLTWH(o.x - ow / 2, g._groundY - oh, ow, oh));
  }

  // ── Pickup ─────────────────────────────────────────────────────────────────
  void _drawPickup(Canvas canvas, _Pickup p) {
    final asset = switch (p.kind) {
      PickupKind.coin       => A.goldCoin,
      PickupKind.egg        => A.egg,
      PickupKind.goldenEgg  => A.goldenEgg,
      PickupKind.rainbowEgg => A.rainbowEgg,
    };
    final image = img(asset);
    if (image == null) return;
    final s = g._size.height * 0.065;
    final cy = g._groundY - p.alt - s / 2;
    _drawFitCenter(
        canvas, image, Rect.fromCenter(center: Offset(p.x, cy), width: s, height: s));
  }

  // ── Chicken ────────────────────────────────────────────────────────────────
  void _drawChicken(Canvas canvas, Size size) {
    final image = img(A.chicken);
    if (image == null) return;

    // Blink only after a real hit (not during start-of-run protection)
    if (g._hitFlash && g._invincible > 0 && (g._invincible * 8).floor().isOdd) return;

    final ch = size.height * 0.14;
    final cw = ch * 1.05;
    final cx = size.width * 0.24;
    final feetY = g._groundY - g._chickenAlt;
    final bob = g._chickenAlt > 0
        ? 0.0
        : math.sin(g._runCycle) * ch * 0.025;
    final box = Rect.fromLTWH(cx - cw / 2, feetY - ch + bob, cw, ch);

    canvas.save();
    if (g._chickenAlt > 0) {
      canvas.translate(box.center.dx, box.center.dy);
      canvas.rotate(-0.10);
      canvas.translate(-box.center.dx, -box.center.dy);
    }
    _drawFitBottom(canvas, image, box);
    canvas.restore();
  }

  // ── Farmer ─────────────────────────────────────────────────────────────────
  void _drawFarmer(Canvas canvas, Size size) {
    final image = img(A.farmer);
    if (image == null) return;
    final fh = size.height * 0.15;
    final fw = fh * 0.92;
    // Farmer starts well off-screen to the left; lunges slightly on hit.
    final baseX = size.width * (-0.18 + 0.08 * g._farmerLunge);
    final cx = baseX + fw / 2;
    final bob = math.sin(g._runCycle * 0.85) * fh * 0.025;
    final box = Rect.fromLTWH(
        cx - fw / 2, g._groundY - fh + (g._running ? bob : 0), fw, fh);
    _drawFitBottom(canvas, image, box);
  }

  // ── Drawing helpers ────────────────────────────────────────────────────────
  void _drawFitBottom(Canvas canvas, ui.Image image, Rect box) {
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final scale = math.min(box.width / iw, box.height / ih);
    final dw = iw * scale;
    final dh = ih * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, ih),
      Rect.fromLTWH(box.center.dx - dw / 2, box.bottom - dh, dw, dh),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _drawFitCenter(Canvas canvas, ui.Image image, Rect box) {
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final scale = math.min(box.width / iw, box.height / ih);
    final dw = iw * scale;
    final dh = ih * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, ih),
      Rect.fromLTWH(box.center.dx - dw / 2, box.center.dy - dh / 2, dw, dh),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _GamePainter old) => true;
}
