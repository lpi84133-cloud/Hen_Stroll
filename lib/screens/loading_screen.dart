import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_assets.dart';
import 'menu_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final Animation<double> _progress;
  late final AnimationController _dotsController;

  bool _navigated = false;
  bool _precached = false;

  @override
  void initState() {
    super.initState();

    // The loading screen is allowed to be shown in any orientation.
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Progress fills in visible stages (fast / pause / fast) but ALWAYS
    // finishes exactly at 1.0 so it can never get stuck at e.g. 97%.
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );

    _progress = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem(tween: Tween(begin: 0.00, end: 0.22), weight: 16),
      TweenSequenceItem(tween: Tween(begin: 0.22, end: 0.27), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.27, end: 0.51), weight: 16),
      TweenSequenceItem(tween: Tween(begin: 0.51, end: 0.57), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.57, end: 0.80), weight: 16),
      TweenSequenceItem(tween: Tween(begin: 0.80, end: 0.86), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.86, end: 1.00), weight: 20),
    ]).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goNext();
      }
    });

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _progressController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      _precacheAssets();
    }
  }

  Future<void> _precacheAssets() async {
    for (final path in A.preload) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Ignore individual asset failures so loading never hangs.
      }
      if (!mounted) return;
    }
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    // Gameplay and menu are strictly portrait.
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MenuScreen(),
        transitionsBuilder: (context, anim, secondaryAnimation, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OrientationBuilder(
        builder: (context, orientation) {
          final isPortrait = orientation == Orientation.portrait;
          final size = MediaQuery.of(context).size;

          final bg = isPortrait ? A.verticalLoading : A.horizontalLoading;

          // Bar is noticeably smaller on the horizontal (landscape) layout.
          final double barWidth = isPortrait
              ? size.width * 0.70
              : size.width * 0.40;
          final double barHeight = isPortrait ? 22 : 16;

          final loadingBlock = _LoadingBlock(
            progress: _progress,
            dots: _dotsController,
            barWidth: barWidth,
            barHeight: barHeight,
            compact: !isPortrait,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(bg, fit: BoxFit.cover),
              if (isPortrait)
                // Portrait: place the bar near the very bottom of the screen.
                Positioned(
                  bottom: size.height * 0.06,
                  left: 0,
                  right: 0,
                  child: loadingBlock,
                )
              else
                // Landscape: bar at the very bottom so it doesn't overlap the logo.
                Positioned(
                  bottom: size.height * 0.05,
                  left: 0,
                  right: 0,
                  child: loadingBlock,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({
    required this.progress,
    required this.dots,
    required this.barWidth,
    required this.barHeight,
    required this.compact,
  });

  final Animation<double> progress;
  final Animation<double> dots;
  final double barWidth;
  final double barHeight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // "Loading" with animated dots ABOVE the bar.
        AnimatedBuilder(
          animation: dots,
          builder: (context, _) {
            final count = (dots.value * 4).floor() % 4;
            final dotsStr = '.' * count;
            return _OutlinedText(
              'Loading$dotsStr',
              fontSize: compact ? 20 : 26,
            );
          },
        ),
        SizedBox(height: compact ? 8 : 12),
        // Horizontal progress bar, fills left -> right.
        _ProgressBar(
          progress: progress,
          width: barWidth,
          height: barHeight,
        ),
        SizedBox(height: compact ? 6 : 10),
        // Percentage BELOW the bar, in sync with the bar.
        AnimatedBuilder(
          animation: progress,
          builder: (context, _) {
            final pct = (progress.value * 100).round().clamp(0, 100);
            return _OutlinedText('$pct%', fontSize: compact ? 18 : 22);
          },
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.progress,
    required this.width,
    required this.height,
  });

  final Animation<double> progress;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: radius,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) {
            return Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.value.clamp(0.0, 1.0),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFE259), Color(0xFFF6A21A)],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OutlinedText extends StatelessWidget {
  const _OutlinedText(this.text, {required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = const Color(0xFF5A3A12),
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
