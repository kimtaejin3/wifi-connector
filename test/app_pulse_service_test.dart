import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_connector/core/services/app_pulse_service.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/wifi_history_store.dart';

class _MemStore implements SecureKeyValueStore {
  _MemStore([Map<String, String>? initial]) : _data = {...?initial};
  final Map<String, String> _data;

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

void main() {
  test('skips in debug mode', () async {
    final store = _MemStore();
    var calls = 0;
    await AppPulseService.reportFirstLaunchIfNeeded(
      store: store,
      releaseModeOverride: false,
      sender: (_, __) async {
        calls++;
        return 200;
      },
    );
    expect(calls, 0);
    expect(await store.read(AppPulseService.sentKey), isNull);
  });

  test('skips existing user with saved wifi history and marks sent', () async {
    final store = _MemStore({'wifi_history_v1': '[{"ssid":"Cafe"}]'});
    var calls = 0;
    await AppPulseService.reportFirstLaunchIfNeeded(
      store: store,
      releaseModeOverride: true,
      platformOverride: 'ios',
      sender: (_, __) async {
        calls++;
        return 200;
      },
    );
    expect(calls, 0);
    expect(await store.read(AppPulseService.sentKey), '1');
  });

  test('sends on first launch and marks sent only after 2xx', () async {
    final store = _MemStore();
    Map<String, Object>? sentBody;
    await AppPulseService.reportFirstLaunchIfNeeded(
      store: store,
      releaseModeOverride: true,
      platformOverride: 'android',
      sender: (_, body) async {
        sentBody = body;
        return 503;
      },
    );
    expect(sentBody, isNotNull);
    expect(await store.read(AppPulseService.sentKey), isNull);

    await AppPulseService.reportFirstLaunchIfNeeded(
      store: store,
      releaseModeOverride: true,
      platformOverride: 'android',
      sender: (_, body) async {
        sentBody = body;
        return 200;
      },
    );
    expect(sentBody, {
      'app': 'wifilens',
      'platform': 'android',
      'version': '1.0.16',
      'type': 'new_user',
    });
    expect(await store.read(AppPulseService.sentKey), '1');
  });
}
