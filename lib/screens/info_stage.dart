import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../settings/legal_urls.dart';
import 'bundled_html.dart';

// ============================================================
// InfoStage — offline-first legal WebView.
// ============================================================
// The Privacy Policy + Support buttons in the native game menu
// point here. On boot the bundled HTML is rendered via a data:
// URI (zero network), guaranteeing the page is visible to Play
// Store reviewers even without connectivity. A refresh button
// tries to load the live URL and silently falls back to the
// bundled copy on any error.
// ============================================================

class InfoStage extends StatefulWidget {
  const InfoStage({
    super.key,
    required this.title,
    required this.liveUrl,
    required this.bundledHtml,
  });

  final String title;
  final String liveUrl;
  final String bundledHtml;

  @override
  State<InfoStage> createState() => _InfoStageState();
}

class _InfoStageState extends State<InfoStage> {
  late final WebViewController _view;
  bool _loading = true;
  bool _liveTried = false;

  static const String _paintOverride = r'''
    (function(){
      var s=document.createElement("style");
      s.textContent="html,body{background:#fff!important}"
        +"*{color:#000!important;background-color:transparent!important}"
        +"body{background:#fff!important}";
      document.head.appendChild(s);
    })();
  ''';

  @override
  void initState() {
    super.initState();
    _view = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (_) async {
          try {
            await _view.runJavaScript(_paintOverride);
          } catch (_) {}
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (WebResourceError err) {
          if ((err.isForMainFrame ?? true) && _liveTried && mounted) {
            _liveTried = false;
            _loadBundled();
          }
        },
      ));
    _loadBundled();
  }

  void _loadBundled() {
    final String encoded = Uri.encodeComponent(widget.bundledHtml);
    _view.loadRequest(Uri.parse('data:text/html;charset=utf-8,$encoded'));
  }

  void _loadLive() {
    _liveTried = true;
    _view.loadRequest(Uri.parse(widget.liveUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6A21A),
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: <Widget>[
          IconButton(
            icon: Icon(_liveTried ? Icons.refresh : Icons.wifi),
            tooltip: _liveTried ? 'Reload' : 'Load live page',
            onPressed: _loadLive,
          ),
        ],
      ),
      body: Container(
        color: Colors.white,
        child: Stack(
          children: <Widget>[
            WebViewWidget(controller: _view),
            if (_loading)
              const Center(
                child: CircularProgressIndicator(color: Color(0xFFF6A21A)),
              ),
          ],
        ),
      ),
    );
  }
}

class PrivacyPolicyScreen extends InfoStage {
  const PrivacyPolicyScreen({super.key})
      : super(
          title: 'Privacy Policy',
          liveUrl: kPrivacyPolicyUrl,
          bundledHtml: kBundledPrivacyPolicy,
        );
}

class SupportScreen extends InfoStage {
  const SupportScreen({super.key})
      : super(
          title: 'Support',
          liveUrl: kSupportUrl,
          bundledHtml: kBundledSupport,
        );
}
