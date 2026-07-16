import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'local_store.dart';
import 'mimic_client.dart';

// ============================================================
// AlertsBox — Firebase Messaging + local notification bridge.
// ============================================================
// Cold-start push taps (app was killed) stash the deep link so
// the shell opens it on next boot; warm taps (background /
// foreground) deliver the link live via [onIncomingLink] without
// persisting it (push links are one-shot).
//
// [FINGERPRINT] channelId + channelName + small-icon vector must
// match:
//   • AndroidManifest.xml
//     `com.google.firebase.messaging.default_notification_channel_id`
//   • android/app/src/main/res/drawable/ic_notification.xml
// ============================================================

const String kHenChannelId = 'hen_alerts_v1';
const String kHenChannelName = 'Hen Stroll Notifications';
const String _iconRef = '@drawable/ic_notification';

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {
  // The OS renders background notifications for us; the tap is
  // dispatched on resume (warm) or boot (cold) — nothing to do
  // in this isolate.
}

class AlertsBox {
  AlertsBox(this._store);

  final LocalStore _store;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fm;
  String? _token;
  bool _wired = false;

  /// Warm push link delivery → loaded straight into the WebView.
  void Function(String link)? onIncomingLink;

  /// Fires when FCM rotates the token → re-post to the gate.
  void Function(String token)? onTokenRotated;

  String? get token => _token;

  Future<void> boot() async {
    if (_wired) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

      await _initLocal();

      _token = await _fm!.getToken();
      _fm!.onTokenRefresh.listen((String t) {
        _token = t;
        onTokenRotated?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      final RemoteMessage? initial = await _fm!.getInitialMessage();
      if (initial != null) _onColdTap(initial);

      _wired = true;
    } catch (_) {
      // Firebase not configured yet — alerts stay dormant.
    }
  }

  Future<void> _initLocal() async {
    const AndroidInitializationSettings android =
        AndroidInitializationSettings(_iconRef);
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        final String? payload = r.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final Map<String, dynamic> data =
              jsonDecode(payload) as Map<String, dynamic>;
          final String? link = data['url'] as String?;
          if (link != null && link.isNotEmpty) onIncomingLink?.call(link);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? apl = _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await apl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kHenChannelId,
          kHenChannelName,
          description: 'Updates and offers',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Asks the OS for notification permission (Android 13+ system
  /// dialog). Records an OS-denied flag so the invite screen never
  /// loops back.
  Future<bool> askPermission() async {
    if (_fm == null) return false;
    final NotificationSettings settings = await _fm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final AuthorizationStatus status = settings.authorizationStatus;
    final bool granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;

    await _store.markAlertsAllowed(granted);
    if (status == AuthorizationStatus.denied) {
      await _store.markAlertsOsBlocked();
    }
    return granted;
  }

  Future<void> _onForeground(RemoteMessage message) async {
    final RemoteNotification? n = message.notification;
    if (n == null || !Platform.isAndroid) return;

    AndroidNotificationDetails? details;
    final String? imageUrl = n.android?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final Uint8List? bytes = await _fetchImage(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          kHenChannelId,
          kHenChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _iconRef,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon:
                const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      }
    }

    details ??= const AndroidNotificationDetails(
      kHenChannelId,
      kHenChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: _iconRef,
    );

    await _local.show(
      n.hashCode,
      n.title,
      n.body,
      NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      _store.stashPendingLink(link);
    }
  }

  void _onWarmTap(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      onIncomingLink?.call(link);
    }
  }

  Future<Uint8List?> _fetchImage(String url) async {
    try {
      final dynamic res = await mimicClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes as Uint8List;
    } catch (_) {}
    return null;
  }
}
