import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../features/wifi_scanner/data/services/wifi_history_store.dart';

typedef PulseSender = Future<int> Function(Uri uri, Map<String, Object> body);

/// 첫 실행(신규 설치) 시 익명 설치 이벤트만 1회 전송한다.
/// Wi-Fi SSID·비밀번호·카메라 정보나 기기 식별자는 절대 보내지 않으며,
/// 중복 방지는 기기 내 보안 저장소(Keychain/Keystore)로 처리한다.
class AppPulseService {
  static const sentKey = 'app_pulse_first_launch_sent_v1';
  static const _historyKey = 'wifi_history_v1';
  static const appId = 'wifilens';
  static const appVersion = '1.0.16';
  static final endpoint = Uri.parse('https://app-pulse.builder-lab.workers.dev/e');

  static Future<void> reportFirstLaunchIfNeeded({
    SecureKeyValueStore? store,
    bool? releaseModeOverride,
    String? platformOverride,
    PulseSender? sender,
  }) async {
    final isRelease = releaseModeOverride ?? kReleaseMode;
    if (!isRelease) return;

    final kv = store ?? const KeychainKeyValueStore();
    try {
      final alreadySent = await kv.read(sentKey);
      if (alreadySent == '1') return;

      // 기존 사용자는 저장된 Wi-Fi 기록이 이미 있으므로 신규로 보고하지 않고 완료 표시만 남긴다.
      final existingHistory = await kv.read(_historyKey);
      if (existingHistory != null && existingHistory.trim().isNotEmpty && existingHistory.trim() != '[]') {
        await kv.write(sentKey, '1');
        return;
      }
    } catch (_) {
      // 저장소 접근 불가 시 전송하지 않고 다음 실행에 재시도한다.
      return;
    }

    final platform = platformOverride ?? _detectPlatform();
    final payload = <String, Object>{
      'app': appId,
      'platform': platform,
      'version': appVersion,
      'type': 'new_user',
    };

    try {
      final status = await (sender ?? _defaultSend)(endpoint, payload);
      if (status >= 200 && status < 300) {
        await kv.write(sentKey, '1');
      }
    } catch (_) {
      // 네트워크 오류는 무시하고 다음 실행에 재시도한다.
    }
  }

  static String _detectPlatform() {
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    return 'unknown';
  }

  static Future<int> _defaultSend(Uri uri, Map<String, Object> body) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 6));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final resp = await req.close().timeout(const Duration(seconds: 6));
      await resp.drain<void>();
      return resp.statusCode;
    } finally {
      client.close(force: true);
    }
  }
}
