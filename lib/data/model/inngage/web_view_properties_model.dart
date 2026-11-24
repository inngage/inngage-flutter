import 'package:flutter/material.dart';

class InngageWebViewProperties {
  InngageWebViewProperties({
    this.backgroundColor = Colors.white,
    this.appBarColor = Colors.blue,
    this.loaderColor = Colors.blue,
    this.appBarText = const Text('Webview'),
    this.withZoom = true,
    this.withLocalStorage = true,
    this.debuggingEnabled = false,
    this.withJavascript = true,
    this.customLoading,
    this.coldStartDelay = Duration.zero,
  });
  Color backgroundColor;
  Color appBarColor;

  /// Color of the default loader (progress bar + spinner) shown while the
  /// page loads. Ignored when [customLoading] is set.
  Color loaderColor;
  Text appBarText;
  bool withZoom;
  bool withLocalStorage;
  bool debuggingEnabled;
  bool withJavascript;

  /// Replaces the default loader, centered over the WebView while the page
  /// loads.
  Widget? customLoading;

  /// Extra wait before opening the WebView when the notification click
  /// launched the app (cold start), counted after the navigator is ready.
  /// Use it when the app shows a splash that replaces the route stack
  /// (`pushReplacement`/`pushAndRemoveUntil`), which would otherwise remove
  /// the WebView. Defaults to no delay.
  Duration coldStartDelay;
}
