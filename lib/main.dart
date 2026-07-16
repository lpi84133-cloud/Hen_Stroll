import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'analytics/insight.dart';
import 'connectors/alerts_box.dart';
import 'connectors/local_store.dart';
import 'connectors/mimic_client.dart';
import 'connectors/route_fetcher.dart';
import 'connectors/tracker_link.dart';
import 'connectors/web_pulse.dart';
import 'frame/root_frame.dart';

// ============================================================
// main.dart — bootstrap.
// ============================================================
// Wiring order (must remain intact — see the guide):
//   1. WidgetsFlutterBinding.ensureInitialized()
//   2. Firebase + AppCheck — inside try/catch so a missing
//      google-services.json falls through to the native game
//      instead of crashing on start.
//   3. All four orientations enabled for loading + WebView; the
//      game re-locks to portrait inside EntryPilot._routeNative.
//   4. Transparent status bar with light icons — the loading
//      artwork must draw edge-to-edge.
//   5. mimicClient.prime() — forges the device UA before any
//      connector uses it.
//   6. LocalStore.warmUp() — preloads SharedPreferences so the
//      first frame of EntryPilot can decide synchronously.
//   7. Connectors are constructed; alerts + tracker boot inside
//      the pilot once the UI is mounted.
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (_) {}

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await mimicClient.prime();

  final LocalStore store = LocalStore();
  await store.warmUp();

  final WebPulse pulse = WebPulse();
  final TrackerLink tracker = TrackerLink();
  final RouteFetcher fetcher = RouteFetcher(store);
  final AlertsBox alerts = AlertsBox(store);

  runApp(ClarityWidget(
    clarityConfig: Insight.config,
    app: RootFrame(
      store: store,
      pulse: pulse,
      tracker: tracker,
      fetcher: fetcher,
      alerts: alerts,
    ),
  ));
}
