import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../inngage_plugin.dart';
import 'inngage_webview_page.dart';

class InngageNotification {
  static void openCommonNotification(
      {required Map<String, dynamic> data,
      required String appToken,
      bool inBack = false}) async {
    if (InngageProperties.isInOpen) return;
    InngageProperties.isInOpen = true;
    Future.delayed(const Duration(seconds: 4))
        .then((value) => InngageProperties.isInOpen = false);

    if (InngageProperties.getDebugMode()) {
      debugPrint("openCommonNotification: $data");
    }

    String? notificationId = '';

    if (data.containsKey('notId')) {
      notificationId = data['notId'];
    }

    processUTMParameters(data);

    // Fire-and-forget: the open callback must not hold the deep link or the
    // WebView back while the request is in flight.
    if (notificationId != null) {
      unawaited(InngageSDK.registerNotification(
              notId: notificationId, appToken: appToken)
          .catchError((Object e) => debugPrint(e.toString())));
    }

    final String type = data['type'] ?? '';
    final String url = data['url'] ?? '';

    final titleNotification = data['title'];
    final messageNotification = data['message'];

    if (type.isEmpty) {
      return;
    }
    switch (type) {
      case 'deep':
        if (!InngageProperties.blockDeepLink) {
          InngageUtils.launchURL(url);
        }

        return;
      case 'inapp':
        showCustomNotification(
          messageNotification: messageNotification,
          titleNotification: titleNotification,
          url: url,
          coldStart: inBack,
        );

        break;
    }
  }

  static Future<void> processUTMParameters(Map<String, dynamic> data) async {
    if (data.containsKey('inn_utm_source')) {
      debugPrint('Capturando e enviando parâmetros do UTM');

      final utmSource = data['inn_utm_source']?.toString();
      final utmCampaign = data['inn_utm_campaign']?.toString();
      final utmMedium = data['inn_utm_medium']?.toString();
      final utmTerm = data['inn_utm_term']?.toString();

      Map<String, String> utmData = {
        if (utmSource != null && utmSource.isNotEmpty) "utm_source": utmSource,
        if (utmCampaign != null && utmCampaign.isNotEmpty)
          "utm_campaign": utmCampaign,
        if (utmMedium != null && utmMedium.isNotEmpty) "utm_medium": utmMedium,
        if (utmTerm != null && utmTerm.isNotEmpty) "utm_term": utmTerm
      };

      if (utmData.isNotEmpty) {
        debugPrint('UTM Data: ${jsonEncode(utmData)}');
        await AnalyticsService().sendUTMParameters(utmData);
      } else {
        debugPrint('Nenhum parâmetro UTM válido foi capturado.');
      }
    }
  }

  /// Opens [url] in the SDK WebView as soon as the host navigator is ready.
  /// [coldStart] is true when the click launched the app; it then also waits
  /// [InngageWebViewProperties.coldStartDelay].
  static void showCustomNotification({
    required String? titleNotification,
    required String messageNotification,
    required String url,
    bool coldStart = false,
  }) async {
    final coldStartDelay =
        InngageProperties.inngageWebViewProperties.coldStartDelay;
    if (coldStart && coldStartDelay > Duration.zero) {
      await Future<void>.delayed(coldStartDelay);
    }

    final navigator = await waitForNavigator();
    if (navigator == null) {
      if (InngageProperties.getDebugMode()) {
        debugPrint('Inngage: navigatorKey is not attached to a Navigator; '
            'the WebView for "$url" was not opened.');
      }
      return;
    }

    navigator.push(
      MaterialPageRoute(
        builder: (_) => InngageWebViewPage(url: url, title: getBaseUrl(url)),
      ),
    );
  }

  static String getBaseUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return '${uri.scheme}://${uri.host}/';
    } catch (e) {
      return url;
    }
  }
}
