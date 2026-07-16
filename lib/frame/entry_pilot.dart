import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../analytics/insight.dart';
import '../app_assets.dart';
import '../connectors/alerts_box.dart';
import '../connectors/local_store.dart';
import '../connectors/route_fetcher.dart';
import '../connectors/tracker_link.dart';
import '../connectors/web_pulse.dart';
import '../contract/entry_mode.dart';
import '../contract/route_verdict.dart';
import '../screens/menu_screen.dart';
import '../stages/alert_optin_stage.dart';
import '../stages/no_link_stage.dart';
import '../stages/portal_stage.dart';

// ============================================================
// EntryPilot — loading screen + gray/native decision engine.
// ============================================================
// The single startup route. Runs the connectivity/attribution/
// gate pipeline while animating a progress bar + dotted "Loading"
// caption. Directly implements the state machine in
// .cursor/rules/android_gray_guide.md §"Gray Flow State Machine".
//
// [FIRST-LAUNCH UX INVARIANT]
// On a first launch with no connectivity we jump to NoLinkStage
// on frame ONE, *before* touching AppsFlyer (otherwise the SDK
// stalls the loader for tens of seconds on an offline install).
// Retry rebuilds the full pipeline from EntryPilot.initState.
// ============================================================

class EntryPilot extends StatefulWidget {
  const EntryPilot({
    super.key,
    required this.store,
    required this.pulse,
    required this.tracker,
    required this.fetcher,
    required this.alerts,
  });

  final LocalStore store;
  final WebPulse pulse;
  final TrackerLink tracker;
  final RouteFetcher fetcher;
  final AlertsBox alerts;

  @override
  State<EntryPilot> createState() => _EntryPilotState();
}

class _EntryPilotState extends State<EntryPilot>
    with SingleTickerProviderStateMixin {
  double _progress = 0.05;
  bool _routed = false;
  late final AnimationController _dots;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    widget.alerts.onTokenRotated = _repostToken;
    Insight.screen('loading');
    _pilot();
  }

  @override
  void dispose() {
    widget.alerts.onTokenRotated = null;
    _dots.dispose();
    super.dispose();
  }

  void _bumpProgress(double value) {
    if (mounted) setState(() => _progress = value);
  }

  Future<void> _pilot() async {
    await widget.alerts.boot();
    _bumpProgress(0.2);

    switch (widget.store.readEntry()) {
      case EntryMode.garden:
        await _routeNative(seed: 0.4);
        break;
      case EntryMode.portal:
        await _resumePortal();
        break;
      case EntryMode.fresh:
        await _firstBoot();
        break;
    }
  }

  Future<void> _firstBoot() async {
    if (!await widget.pulse.isOnline()) {
      _routeOffline();
      return;
    }
    _bumpProgress(0.4);

    await widget.tracker.ignite();
    await Future.wait<void>(<Future<void>>[
      widget.tracker.awaitInstall(),
      widget.tracker.awaitDeepLink(),
    ]);
    _bumpProgress(0.7);

    final RouteVerdict verdict = await _ask();
    if (verdict.approved && verdict.hasDestination) {
      await widget.store.writeEntry(EntryMode.portal);
      _bumpProgress(1.0);
      await _settle();
      _routePortal(verdict.destination!);
    } else {
      await widget.store.writeEntry(EntryMode.garden);
      await _routeNative(seed: 0.85);
    }
  }

  Future<void> _resumePortal() async {
    if (!await widget.pulse.isOnline()) {
      _bumpProgress(1.0);
      _routeOffline();
      return;
    }
    _bumpProgress(0.4);

    final String? pending = await widget.store.takePendingLink();
    if (pending != null) {
      _bumpProgress(1.0);
      await _settle();
      _routePortal(pending, reason: 'push_link');
      return;
    }

    final String? cached = await widget.store.readCachedLink();

    await widget.tracker.ignite();
    await Future.wait<void>(<Future<void>>[
      widget.tracker.awaitInstall(seconds: 10),
      widget.tracker.awaitDeepLink(),
    ]);
    _bumpProgress(0.7);

    final RouteVerdict verdict = await _ask();
    _bumpProgress(1.0);
    await _settle();

    if (verdict.approved && verdict.hasDestination) {
      _routePortal(verdict.destination!);
    } else if (cached != null) {
      _routePortal(cached, reason: 'cached_link');
    } else {
      _routeOffline();
    }
  }

  Future<RouteVerdict> _ask() async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.tracker.assembleBody(
      locale: locale,
      pushToken: widget.alerts.token,
    );
    // Identify by AppsFlyer id + attach attribution tags for session slicing.
    Insight.identify(
      body['af_id']?.toString(),
      tags: <String, String>{
        'af_status': body['af_status']?.toString() ?? '',
        'media_source': body['media_source']?.toString() ?? '',
        'campaign': body['campaign']?.toString() ?? '',
        'os': body['os']?.toString() ?? '',
        'locale': body['locale']?.toString() ?? '',
      },
    );
    return widget.fetcher.query(body);
  }

  void _repostToken(String token) async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.tracker.assembleBody(
      locale: locale,
      pushToken: token,
    );
    widget.fetcher.query(body);
  }

  Future<void> _settle() =>
      Future<void>.delayed(const Duration(milliseconds: 350));

  Future<void> _routeNative({required double seed}) async {
    _bumpProgress(seed);
    Insight.tag('run_mode', 'native');
    Insight.event('route_native');
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    await _warmGameArt();
    _bumpProgress(1.0);
    await _settle();
    if (_routed || !mounted) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MenuScreen()),
    );
  }

  Future<void> _warmGameArt() async {
    for (final String path in A.preload) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {}
    }
  }

  void _routePortal(String link, {String reason = 'web'}) {
    if (_routed || !mounted) return;
    _routed = true;
    Insight.tag('run_mode', 'web');
    Insight.event('route_$reason');
    if (widget.store.shouldOfferAlerts()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => AlertOptInStage(
            store: widget.store,
            alerts: widget.alerts,
            pulse: widget.pulse,
            contentLink: link,
          ),
        ),
      );
    } else {
      // Returning user — classify notification status without showing screen.
      Insight.tag(
        'notif_permission',
        widget.store.alertsAllowed()
            ? 'granted'
            : widget.store.alertsOsBlocked()
                ? 'os_denied'
                : 'snoozed',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PortalStage(
            link: link,
            store: widget.store,
            alerts: widget.alerts,
            pulse: widget.pulse,
          ),
        ),
      );
    }
  }

  void _routeOffline() {
    if (_routed || !mounted) return;
    _routed = true;
    Insight.event('route_offline');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NoLinkStage(
          onRetryBuild: (_) => EntryPilot(
            store: widget.store,
            pulse: widget.pulse,
            tracker: widget.tracker,
            fetcher: widget.fetcher,
            alerts: widget.alerts,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape ? A.horizontalLoading : A.verticalLoading;

    final double barWidth =
        landscape ? size.width * 0.45 : size.width * 0.70;
    final double barHeight = landscape ? 16 : 22;
    final double bottomInset =
        landscape ? size.height * 0.06 : size.height * 0.07;

    return Scaffold(
      backgroundColor: const Color(0xFF1F2A18),
      body: PopScope(
        canPop: false,
        child: IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(bg, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Colors.transparent, Color(0x88000000)],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: bottomInset,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    AnimatedBuilder(
                      animation: _dots,
                      builder: (BuildContext context, _) {
                        final int n = (_dots.value * 4).floor() % 4;
                        return _StrokedText(
                          'Loading${'.' * n}',
                          size: landscape ? 20 : 26,
                        );
                      },
                    ),
                    SizedBox(height: landscape ? 8 : 12),
                    _RunwayBar(
                      value: _progress,
                      width: barWidth,
                      height: barHeight,
                    ),
                    SizedBox(height: landscape ? 6 : 10),
                    _StrokedText(
                      '${(_progress * 100).round()}%',
                      size: landscape ? 18 : 22,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunwayBar extends StatelessWidget {
  const _RunwayBar({
    required this.value,
    required this.width,
    required this.height,
  });

  final double value;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(height);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: radius,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.black38,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            width: width * value.clamp(0.0, 1.0),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[Color(0xFFFFE259), Color(0xFFF6A21A)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrokedText extends StatelessWidget {
  const _StrokedText(this.label, {required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            height: 1.0,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = const Color(0xFF5A3A12),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            height: 1.0,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
