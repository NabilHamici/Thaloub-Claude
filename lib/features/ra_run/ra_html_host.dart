import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../design_system/design_system.dart';

/// Hosts the Claude HTML preview (`assets/games/thaloob_run.html`) with full
/// art/rig/runner fidelity, bridged back to Flutter for complete / home.
class RaHtmlHost extends StatefulWidget {
  const RaHtmlHost({
    super.key,
    required this.mode,
    this.onComplete,
    this.onHome,
  });

  /// `clip` | `run` | `full`
  final String mode;
  final VoidCallback? onComplete;
  final VoidCallback? onHome;

  @override
  State<RaHtmlHost> createState() => _RaHtmlHostState();
}

class _RaHtmlHostState extends State<RaHtmlHost> {
  WebViewController? _controller;
  Object? _error;
  bool _pageReady = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    try {
      final String html =
          await rootBundle.loadString('assets/games/thaloob_run.html');
      final WebViewController controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(const Color(0xFF150C33));
      await controller.addJavaScriptChannel(
        'ThaloobHost',
        onMessageReceived: (JavaScriptMessage msg) {
          switch (msg.message) {
            case 'complete':
              widget.onComplete?.call();
            case 'home':
              widget.onHome?.call();
          }
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) {
              setState(() => _pageReady = true);
            }
          },
        ),
      );
      // Hide the in-HTML start screen; Flutter owns the first tap (audio unlock).
      final String injected = html.replaceFirst(
        '#start{position:absolute;inset:0;z-index:60;',
        '#start{display:none!important;position:absolute;inset:0;z-index:60;',
      );
      await controller.loadHtmlString(
        injected,
        baseUrl: 'https://localhost/',
      );
      if (!mounted) {
        return;
      }
      setState(() => _controller = controller);
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _error = e);
    }
  }

  Future<void> _start() async {
    if (_started || _controller == null) {
      return;
    }
    setState(() => _started = true);
    await _controller!.runJavaScript(
      "window.thaloobStart('${widget.mode}');",
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return ColoredBox(
        color: const Color(0xFF150C33),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر تحميل المشهد\n$_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
            ),
          ),
        ),
      );
    }
    if (_controller == null) {
      return const ColoredBox(
        color: Color(0xFF150C33),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFB52E)),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        WebViewWidget(controller: _controller!),
        if (!_started)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xEE1B1040),
              child: Center(
                child: BigCtaButton(
                  label: 'هَيّا نَبْدَأ',
                  height: 100,
                  minWidth: 360,
                  onPressed: _pageReady ? _start : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
