// flutter test --no-pub tool/perf_benchmark.dart -r expanded
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/frame_quality.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/ocr_service.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/wifi_history_store.dart';
import 'package:wifi_connector/features/wifi_scanner/domain/services/credential_voter.dart';
import 'package:wifi_connector/features/wifi_scanner/domain/services/wifi_credential_extractor.dart';
import 'package:wifi_connector/features/wifi_scanner/domain/services/wifi_credential_parser.dart';

import '../test/support/ocr_fixture.dart';
import '../test/wifi_history_store_test.dart' show InMemoryStore, entry;

Future<void> measure(String name, int count, Future<void> Function() run) async {
  final samples = <double>[];
  for (var i = 0; i < 14; i++) {
    final timer = Stopwatch()..start();
    await run();
    if (i >= 5) samples.add(timer.elapsedMicroseconds / count);
  }
  samples.sort();
  stdout.writeln('$name median us/op = ${samples[4].toStringAsFixed(2)}');
}

void main() {
  test('Dart scanner benchmark', () async {
    final inputs = OcrFixture.names().map((n) => OcrFixture.load(n).toOcrResult()).toList();
    stdout.writeln('fixtures = ${inputs.length}');
    const parser = WifiCredentialParser();
    const extractor = WifiCredentialExtractor();
    final readings = [
      for (final input in inputs) extractor.fromOcrResults([input]),
    ];
    final frame = Uint8List(1920 * 1080 * 4);
    for (var i = 0; i < frame.length; i++) {
      frame[i] = i ~/ 17;
    }
    var sum = 0.0;
    await measure('BGRA sharpness', 1000, () async {
      for (var i = 0; i < 1000; i++) {
        sum += lumaSharpness(
          frame,
          width: 1080,
          height: 1920,
          bytesPerRow: 4320,
          bytesPerPixel: 4,
          channel: 1,
        );
      }
    });
    await measure('parse layout', inputs.length, () async {
      for (final input in inputs) {
        sum += parser.parse(input.layoutText).candidates.length;
      }
    });
    await measure('uncertainty pair', inputs.length * 5, () async {
      for (var repeat = 0; repeat < 5; repeat++) {
        for (var i = 0; i < inputs.length; i++) {
          final lines = inputs[i].lines;
          sum += uncertainCharIndexes(readings[i].ssid ?? '', lines).length;
          sum += uncertainCharIndexes(readings[i].password ?? '', lines).length;
        }
      }
    });
    await measure('extract incl parse', inputs.length, () async {
      for (final input in inputs) {
        sum += extractor.fromOcrResults([input]).candidates.length;
      }
    });
    final reading = readings.firstWhere((r) => r.hasSsid && r.hasPassword);
    var updates = 0;
    await measure('add + vote + hold', 1000, () async {
      final voter = CredentialVoter();
      var shown = const VoteResult();
      updates = 0;
      for (var i = 0; i < 1000; i++) {
        voter.add(reading);
        final next = voter.vote().heldOver(shown);
        if (next.bannerContent != shown.bannerContent) updates++;
        shown = next;
      }
    });
    stdout.writeln('banner updates / 1000 = $updates');
    final history = WifiHistoryStore(store: InMemoryStore());
    for (var i = 0; i < WifiHistoryStore.maxEntries; i++) {
      await history.save(entry('sample$i'));
    }
    await measure('load 50 memory', 100, () async {
      for (var i = 0; i < 100; i++) {
        sum += (await history.load()).length;
      }
    });
    expect(sum, greaterThan(0));
  });
}
