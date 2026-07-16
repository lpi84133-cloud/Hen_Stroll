import 'package:flutter/material.dart';

import '../connectors/alerts_box.dart';
import '../connectors/local_store.dart';
import '../connectors/route_fetcher.dart';
import '../connectors/tracker_link.dart';
import '../connectors/web_pulse.dart';
import '../settings/hen_config.dart';
import 'entry_pilot.dart';

/// Root widget. Owns the long-lived connectors and hands them to
/// the entry pilot. Title tracks HenConfig.displayName so the
/// store listing stays in sync — never hard-code the app title
/// here.
class RootFrame extends StatelessWidget {
  const RootFrame({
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: HenConfig.displayName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6A21A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFF87CEEB),
      ),
      home: EntryPilot(
        store: store,
        pulse: pulse,
        tracker: tracker,
        fetcher: fetcher,
        alerts: alerts,
      ),
    );
  }
}
