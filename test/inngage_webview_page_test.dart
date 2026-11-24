import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inngage_plugin/data/model/inngage/web_view_properties_model.dart';
import 'package:inngage_plugin/dialogs/inngage_webview_page.dart';
import 'package:inngage_plugin/shared/inngage_properties.dart';

Widget _app() => MaterialApp(
      navigatorKey: InngageProperties.navigatorKey,
      home: const SizedBox(),
    );

Widget _loader(int progress, InngageWebViewProperties properties) =>
    MaterialApp(
      home: Scaffold(
        body: InngageWebViewLoader(progress: progress, properties: properties),
      ),
    );

void main() {
  setUp(() {
    InngageProperties.navigatorKey = GlobalKey<NavigatorState>();
  });

  group('waitForNavigator', () {
    testWidgets('returns the navigator right away when it is mounted',
        (tester) async {
      await tester.pumpWidget(_app());

      NavigatorState? result;
      waitForNavigator().then((value) => result = value);
      await tester.pump();

      expect(result, same(InngageProperties.navigatorKey.currentState));
    });

    testWidgets('waits for the host app to attach the navigator (cold start)',
        (tester) async {
      NavigatorState? result;
      var done = false;
      waitForNavigator().then((value) {
        result = value;
        done = true;
      });

      await tester.pump(const Duration(milliseconds: 500));
      expect(done, isFalse);

      await tester.pumpWidget(_app());
      await tester.pump(const Duration(milliseconds: 100));

      expect(done, isTrue);
      expect(result, isNotNull);
      expect(result, same(InngageProperties.navigatorKey.currentState));
    });

    testWidgets('gives up with null after the timeout', (tester) async {
      NavigatorState? result;
      var done = false;
      waitForNavigator(timeout: const Duration(milliseconds: 300))
          .then((value) {
        result = value;
        done = true;
      });

      await tester.pump(const Duration(milliseconds: 200));
      expect(done, isFalse);

      await tester.pump(const Duration(milliseconds: 200));
      expect(done, isTrue);
      expect(result, isNull);
    });
  });

  group('InngageWebViewLoader', () {
    testWidgets('default loader: indeterminate bar and spinner before progress',
        (tester) async {
      await tester.pumpWidget(
          _loader(0, InngageWebViewProperties(loaderColor: Colors.red)));

      final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      final spinner = tester.widget<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator));
      expect(bar.value, isNull);
      expect(bar.color, Colors.red);
      expect(spinner.color, Colors.red);
    });

    testWidgets('default loader: bar follows the reported progress',
        (tester) async {
      await tester.pumpWidget(_loader(40, InngageWebViewProperties()));

      final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(bar.value, closeTo(0.4, 1e-9));
    });

    testWidgets('customLoading replaces the default loader', (tester) async {
      await tester.pumpWidget(_loader(
        40,
        InngageWebViewProperties(customLoading: const Text('Carregando...')),
      ));

      expect(find.text('Carregando...'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  test('coldStartDelay defaults to no delay', () {
    expect(InngageWebViewProperties().coldStartDelay, Duration.zero);
  });
}
