import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_connector/core/theme/app_theme.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/wifi_history_store.dart';
import 'package:wifi_connector/features/wifi_scanner/presentation/screens/history_screen.dart';
import 'package:wifi_connector/features/wifi_scanner/presentation/screens/home_shell.dart';
import 'package:wifi_connector/features/wifi_scanner/presentation/screens/wifi_result_screen.dart';
import 'package:wifi_connector/features/wifi_scanner/presentation/widgets/history_banner.dart';

import 'wifi_history_store_test.dart' show InMemoryStore, entry;

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final mobile = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android});
  const viewType = 'wifi_lens/history_banner';
  final views = find.byWidgetPredicate(
    (w) => w is UiKitView || w is AndroidView,
    skipOffstage: false,
  );
  final calls = <String>[];
  late MethodChannel channel;
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  setUp(() {
    calls.clear();
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        expect(args['viewType'], viewType);
        expect(args.containsKey('params'), isFalse);
        channel = MethodChannel('$viewType/${args['id']}');
        messenger.setMockMethodCallHandler(channel, (message) async {
          expect(message.arguments, isNull);
          calls.add(message.method);
          return null;
        });
      }
      return null;
    });
  });

  Future<void> notify(WidgetTester tester, String method) async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method)),
      null,
    );
    await tester.pump();
  }

  Future<void> history(WidgetTester tester) async {
    final store = WifiHistoryStore(store: InMemoryStore());
    await store.save(entry('sample'));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: HistoryScreen(store: store),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('첫 화면에는 광고 뷰도 요청도 없다. 기록을 열면 1회, 떠나면 해제한다', (tester) async {
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/camera'), (_) async => []);
    for (final name in ['google_mlkit_text_recognizer', 'plugins.it_nomads.com/flutter_secure_storage']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const HomeShell()));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryBanner), findsNothing);
    expect(views, findsNothing);
    expect(calls, isEmpty);
    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    expect(views, findsOneWidget);
    expect(calls, ['load']);
    await notify(tester, 'loaded');
    expect(tester.getBottomLeft(views).dy + 24, tester.getTopLeft(find.byType(NavigationBar)).dy);
    await tester.tap(find.text('안내문'));
    await tester.pumpAndSettle();
    expect(views, findsNothing);
    expect(calls, ['load', 'dispose']);
  }, variant: mobile);

  testWidgets('로드 전·실패 시 높이 0, 성공 시 320×50 하나와 목록 밖 여백', (tester) async {
    await history(tester);
    final slot = find.byType(HistoryBanner);
    final list = find.byType(ListView);
    final full = tester.getSize(list).height;
    expect(tester.getSize(slot).height, 0);
    await notify(tester, 'loaded');
    expect(views, findsOneWidget);
    expect(tester.getSize(views), const Size(320, 50));
    expect(tester.getBottomLeft(list).dy + 24, tester.getTopLeft(views).dy);
    expect(tester.getSize(list).height, full - 98);
    expect(calls, ['load']);
    await notify(tester, 'failed');
    expect(tester.getSize(slot).height, 0);
    expect(tester.getSize(list).height, full);
  }, variant: mobile);

  testWidgets('저장한 항목의 결과 화면에서는 광고 뷰를 해제한다', (tester) async {
    await history(tester);
    await notify(tester, 'loaded');
    await tester.tap(find.text('sample'));
    await tester.pumpAndSettle();
    expect(find.byType(WifiResultScreen), findsOneWidget);
    expect(views, findsNothing);
    expect(calls, ['load', 'dispose']);
  }, variant: mobile);

  testWidgets('비활성화 후 늦은 콜백은 무시하고 복귀하면 다시 확인한다', (tester) async {
    await history(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(views, findsNothing);
    await notify(tester, 'loaded');
    expect(tester.getSize(find.byType(HistoryBanner)).height, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls, ['load', 'dispose', 'load']);
    expect(tester.getSize(find.byType(HistoryBanner)).height, 0);
  }, variant: mobile);

  testWidgets('폭이 320보다 좁으면 요청하지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(319, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await history(tester);
    expect(views, findsNothing);
    expect(calls, isEmpty);
  }, variant: mobile);

  testWidgets('Android는 AndroidView 하나를 쓰고 iOS 뷰는 만들지 않는다', (tester) async {
    await history(tester);
    expect(views, findsOneWidget);
    expect(views.evaluate().single.widget, isA<AndroidView>());
    expect(find.byType(UiKitView, skipOffstage: false), findsNothing);
    expect(calls, ['load']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS는 UiKitView 하나를 쓰고 Android 뷰는 만들지 않는다', (tester) async {
    await history(tester);
    expect(views, findsOneWidget);
    expect(views.evaluate().single.widget, isA<UiKitView>());
    expect(find.byType(AndroidView, skipOffstage: false), findsNothing);
    expect(calls, ['load']);
  }, variant: ios);

  testWidgets('iOS·Android 외 플랫폼은 기록을 열어도 광고를 요청하지 않는다', (tester) async {
    await history(tester);
    expect(views, findsNothing);
    expect(calls, isEmpty);
    expect(tester.getSize(find.byType(HistoryBanner)).height, 0);
  }, variant: TargetPlatformVariant({...TargetPlatform.values}
    ..remove(TargetPlatform.iOS)
    ..remove(TargetPlatform.android)));
}
