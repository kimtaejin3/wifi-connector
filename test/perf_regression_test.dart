import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_connector/features/wifi_scanner/data/models/saved_wifi.dart';
import 'package:wifi_connector/features/wifi_scanner/data/models/wifi_credential.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/frame_quality.dart';
import 'package:wifi_connector/features/wifi_scanner/domain/services/credential_voter.dart';

void main() {
  test('행 패딩이 있어도 같은 위치의 이웃 픽셀을 비교한다', () {
    for (final stride in [1, 4]) {
      const width = 77, height = 53;
      final row = width * stride + 11;
      final bytes = Uint8List.fromList(List.generate(row * height, (i) => i * i % 251));
      final channel = stride == 1 ? 0 : 1;
      int at(int x, int y) => bytes[y * row + x * stride + channel];
      var sum = 0, count = 0;
      for (var y = height ~/ 4; y < height * 3 ~/ 4 - 1; y += 6) {
        for (var x = width ~/ 4; x < width * 3 ~/ 4 - 1; x += 6) {
          sum += (at(x + 1, y) - at(x, y)).abs() + (at(x, y + 1) - at(x, y)).abs();
          count++;
        }
      }
      expect(
        lumaSharpness(
          bytes,
          width: width,
          height: height,
          bytesPerRow: row,
          bytesPerPixel: stride,
          channel: channel,
        ),
        sum / count,
      );
    }
  });

  test('같은 카드도 최신 비밀번호와 표 수를 유지하고 공개 여부가 바뀌면 갱신한다', () {
    final voter = CredentialVoter();
    var shown = const VoteResult();
    var updates = 0;
    for (final password in ['first123', 'other456', '']) {
      for (var i = 0; i < 10; i++) {
        voter.add(WifiCredential(ssid: 'sample', password: password));
        final next = voter.vote().heldOver(shown);
        if (next.bannerContent != shown.bannerContent) updates++;
        shown = next;
      }
      expect(shown.password!.value == password, isTrue);
      expect(shown.password!.support, voter.window);
      expect(shown.password!.agreement, 1);
      expect(shown.password!.uncertainIndexes, isEmpty);
    }
    expect(updates, 2);
  });

  test('진단용 문자열에는 이름과 비밀번호를 넣지 않는다', () {
    const sample = 'private-test';
    final values = [
      SavedWifi(ssid: sample, password: sample, savedAt: DateTime(2026)),
      const WifiCredential(ssid: sample, password: sample),
      for (final type in WifiCandidateType.values) WifiCandidate(value: sample, type: type, score: 1),
    ];
    for (final value in values) {
      expect(value.toString().contains(sample), isFalse);
    }
  });
}
