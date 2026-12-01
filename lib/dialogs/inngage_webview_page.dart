import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/model/inngage/web_view_properties_model.dart';
import '../shared/inngage_properties.dart';

/// Waits until [InngageProperties.navigatorKey] is attached to a mounted
/// navigator, which on a cold start happens only after the host app builds
/// its `MaterialApp`. Returns `null` when it is still missing after
/// [timeout].
///
/// Counts attempts instead of reading a clock so it also runs under the
/// fake time of widget tests.
Future<NavigatorState?> waitForNavigator({
  Duration timeout = const Duration(seconds: 5),
  Duration interval = const Duration(milliseconds: 50),
}) async {
  final attempts = timeout.inMicroseconds ~/ interval.inMicroseconds;
  for (var i = 0; i <= attempts; i++) {
    final state = InngageProperties.navigatorKey.currentState;
    if (state != null && state.mounted) return state;
    if (i < attempts) await Future<void>.delayed(interval);
  }
  return null;
}

/// Full-screen WebView opened by a push notification of type `inapp`. The
/// page (AppBar + loader) is shown right away; the native WebView is only
/// created once the route transition ends, since creating the first WebView
/// of the process (Chromium startup on Android) blocks the UI thread and
/// would otherwise hold the page back after the click.
class InngageWebViewPage extends StatefulWidget {
  const InngageWebViewPage({super.key, required this.url, this.title});

  final String url;

  /// AppBar title; defaults to [url].
  final String? title;

  @override
  State<InngageWebViewPage> createState() => _InngageWebViewPageState();
}

class _InngageWebViewPageState extends State<InngageWebViewPage> {
  WebViewController? _controller;
  Animation<double>? _routeAnimation;
  int _progress = 0;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null || _routeAnimation != null) return;

    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _createController());
    } else {
      _routeAnimation = animation..addStatusListener(_onRouteAnimationStatus);
    }
  }

  void _onRouteAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
    _createController();
  }

  void _createController() {
    if (!mounted || _controller != null) return;
    final properties = InngageProperties.inngageWebViewProperties;
    final controller = WebViewController()
      ..setJavaScriptMode(properties.withJavascript
          ? JavaScriptMode.unrestricted
          : JavaScriptMode.disabled)
      ..enableZoom(properties.withZoom)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) => _finishLoading(),
          onWebResourceError: (error) {
            // A failing subresource (image, script) must not hide the page
            // loader early; only a main-frame error ends the load.
            if (error.isForMainFrame ?? true) _finishLoading();
          },
          onNavigationRequest: (_) => NavigationDecision.navigate,
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
    setState(() => _controller = controller);
  }

  void _finishLoading() {
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? widget.url,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Stack(
        children: [
          if (controller != null) WebViewWidget(controller: controller),
          if (_loading)
            Positioned.fill(
              child: InngageWebViewLoader(
                progress: _progress,
                properties: InngageProperties.inngageWebViewProperties,
              ),
            ),
        ],
      ),
    );
  }
}

/// Loader shown over the WebView while the page loads: the host's
/// [InngageWebViewProperties.customLoading] when set, otherwise a thin
/// progress bar under the AppBar in [InngageWebViewProperties.loaderColor].
/// No spinner by default: pages usually show their own loading state.
class InngageWebViewLoader extends StatelessWidget {
  const InngageWebViewLoader({
    super.key,
    required this.progress,
    required this.properties,
  });

  /// Load progress reported by the WebView, from 0 to 100.
  final int progress;
  final InngageWebViewProperties properties;

  @override
  Widget build(BuildContext context) {
    final custom = properties.customLoading;
    if (custom != null) return Center(child: custom);

    return Align(
      alignment: Alignment.topCenter,
      child: LinearProgressIndicator(
        // Indeterminate until the first progress report (also while the
        // WebView is still being created).
        value: progress > 0 ? progress.clamp(0, 100) / 100 : null,
        color: properties.loaderColor,
        minHeight: 3,
      ),
    );
  }
}
