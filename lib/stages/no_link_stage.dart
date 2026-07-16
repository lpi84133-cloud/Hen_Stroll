import 'package:flutter/material.dart';

import '../analytics/insight.dart';
import '../app_assets.dart';
import '../ui/hen_pill_button.dart';

// ============================================================
// NoLinkStage — "No Wi-Fi" screen.
// ============================================================
// Uses the project-specific artwork (portrait + landscape). A
// single Retry pill overlays the illustration. Per user brief
// there is NO SafeArea on this screen — the button is centred
// horizontally in absolute screen coordinates so display cutouts
// in landscape never shift it off-centre.
//
// Button proportions follow gray_part_pitfalls.md §18:
//   • Portrait  — width 70 %, height 54 dp, bottom 7 % of screen
//   • Landscape — width 35 %, height 50 dp, bottom 10 % of screen
// ============================================================

class NoLinkStage extends StatefulWidget {
  const NoLinkStage({super.key, required this.onRetryBuild});

  final WidgetBuilder onRetryBuild;

  @override
  State<NoLinkStage> createState() => _NoLinkStageState();
}

class _NoLinkStageState extends State<NoLinkStage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Insight.screen('offline');
  }

  Future<void> _retry() async {
    if (_busy) return;
    Insight.event('offline_retry');
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.onRetryBuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape ? A.horizontalNoWifi : A.verticalNoWifi;

    final double buttonWidth = landscape
        ? size.width * 0.32
        : (size.width * 0.72).clamp(220.0, 360.0);
    final double buttonHeight = landscape ? 50 : 54;
    // Portrait no-wifi artwork puts the chicken bottom-centre; the
    // pill sits just under the chicken's feet on the dirt path.
    final double buttonBottom =
        landscape ? size.height * 0.09 : size.height * 0.05;

    return Scaffold(
      backgroundColor: const Color(0xFF1F2A18),
      // Deliberately NO SafeArea — the artwork must reach the true
      // edges of the display (see brief). We centre the button in
      // absolute coordinates so cutouts do not tilt it.
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x99000000)],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: buttonBottom,
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFFF6A21A)),
                      ),
                    )
                  : HenPillButton(
                      label: 'RETRY',
                      width: buttonWidth,
                      height: buttonHeight,
                      compact: landscape,
                      onTap: _retry,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
