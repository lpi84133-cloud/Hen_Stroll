import 'package:flutter/material.dart';

import '../analytics/insight.dart';
import '../app_assets.dart';
import '../connectors/alerts_box.dart';
import '../connectors/local_store.dart';
import '../connectors/web_pulse.dart';
import '../settings/hen_config.dart';
import '../ui/hen_pill_button.dart';
import 'portal_stage.dart';

// ============================================================
// AlertOptInStage — push permission promo.
// ============================================================
// Shown ONCE before the WebView on first entry into gray mode.
// "Accept" fires the OS dialog; "Skip" starts a 3-day cooldown
// (HenConfig.alertInviteCooldown). Either way the user then
// continues to the content.
//
// Buttons:
//   • Both Accept and Skip use the HenPillButton family (gradient
//     pills) so contrast is high on any background (pitfalls §12).
//   • Buttons are horizontally centred in absolute screen coords
//     — NO SafeArea per user brief, so landscape cutouts never
//     tilt them (pitfalls §18).
// ============================================================

class AlertOptInStage extends StatefulWidget {
  const AlertOptInStage({
    super.key,
    required this.store,
    required this.alerts,
    required this.pulse,
    required this.contentLink,
  });

  final LocalStore store;
  final AlertsBox alerts;
  final WebPulse pulse;
  final String contentLink;

  @override
  State<AlertOptInStage> createState() => _AlertOptInStageState();
}

class _AlertOptInStageState extends State<AlertOptInStage> {
  @override
  void initState() {
    super.initState();
    Insight.screen('push_invite');
  }

  Future<void> _accept(BuildContext context) async {
    Insight.event('push_invite_accept');
    final bool granted = await widget.alerts.askPermission();
    Insight.tag('notif_permission', granted ? 'granted' : 'denied');
    Insight.event(granted ? 'push_granted' : 'push_denied');
    if (!granted) {
      await widget.store.writeInviteCooldown(_cooldownStamp());
    }
    if (context.mounted) _forward(context);
  }

  Future<void> _skip(BuildContext context) async {
    Insight.event('push_invite_skip');
    Insight.tag('notif_permission', 'skipped');
    await widget.store.writeInviteCooldown(_cooldownStamp());
    if (context.mounted) _forward(context);
  }

  int _cooldownStamp() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      HenConfig.alertInviteCooldown;

  void _forward(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PortalStage(
          link: widget.contentLink,
          store: widget.store,
          alerts: widget.alerts,
          pulse: widget.pulse,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg =
        landscape ? A.horizontalAlerts : A.verticalAlerts;

    final double primaryWidth = landscape
        ? size.width * 0.36
        : (size.width * 0.70).clamp(220.0, 360.0);
    final double secondaryWidth = landscape
        ? size.width * 0.28
        : (size.width * 0.56).clamp(180.0, 300.0);
    final double gap = landscape ? 10 : 14;
    // Portrait notification artwork has the chicken low-centre — the
    // gradient pills read comfortably over the dirt-path area at the
    // very bottom. Landscape has more head-room, buttons sit higher.
    final double bottom =
        landscape ? size.height * 0.08 : size.height * 0.06;

    return Scaffold(
      backgroundColor: const Color(0xFF1F2A18),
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
            bottom: bottom,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Center(
                  child: HenPillButton(
                    label: 'ACCEPT',
                    width: primaryWidth,
                    height: landscape ? 50 : 54,
                    compact: landscape,
                    onTap: () => _accept(context),
                  ),
                ),
                SizedBox(height: gap),
                Center(
                  child: HenSecondaryButton(
                    label: 'SKIP',
                    width: secondaryWidth,
                    height: landscape ? 44 : 48,
                    compact: landscape,
                    onTap: () => _skip(context),
                  ),
                ),

              ],
            ),
          ),
        ],
      ),
    );
  }
}
