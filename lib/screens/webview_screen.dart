import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../offline_pages.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({
    super.key,
    required this.title,
    required this.url,
    required this.offlineHtml,
  });

  final String title;
  final String url;
  final String offlineHtml;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _showingOffline = true; // starts with offline content

  // Injected after load to guarantee white bg / black text.
  static const String _styleInject = r'''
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
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (_) async {
          try { await _controller.runJavaScript(_styleInject); } catch (_) {}
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (err) {
          // If the live URL failed, fall back to offline HTML — but only once
          // to avoid a reload loop.
          if ((err.isForMainFrame ?? true) && !_showingOffline && mounted) {
            _showingOffline = true;
            _loadOffline();
          }
        },
      ));

    // Always start with the bundled HTML — no network needed.
    _loadOffline();
  }

  void _loadOffline() {
    // Use a data: URI so the WebView makes zero network requests.
    final encoded = Uri.encodeComponent(widget.offlineHtml);
    _controller.loadRequest(
      Uri.parse('data:text/html;charset=utf-8,$encoded'),
    );
  }

  void _loadLive() {
    _showingOffline = false;
    _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6A21A),
        foregroundColor: Colors.white,
        title: Text(widget.title,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          // Refresh → try to load live page; falls back to offline on error.
          IconButton(
            icon: Icon(_showingOffline ? Icons.wifi : Icons.refresh),
            tooltip: _showingOffline ? 'Load live page' : 'Reload',
            onPressed: _loadLive,
          ),
        ],
      ),
      body: Container(
        color: Colors.white,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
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

class PrivacyPolicyScreen extends WebViewScreen {
  const PrivacyPolicyScreen({super.key})
      : super(
          title: 'Privacy Policy',
          url: 'https://henstroll.com/privacy-policy.html',
          offlineHtml: OfflinePages.privacyPolicy,
        );
}

class SupportScreen extends WebViewScreen {
  const SupportScreen({super.key})
      : super(
          title: 'Support',
          url: 'https://henstroll.com/support.html',
          offlineHtml: OfflinePages.support,
        );
}
