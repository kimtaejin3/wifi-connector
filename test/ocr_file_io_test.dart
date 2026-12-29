import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_connector/features/wifi_scanner/data/services/ocr_service.dart';

class _CountingFile extends Fake implements File {
  int reads = 0;

  @override
  Future<Uint8List> readAsBytes() async {
    reads++;
    return Uint8List(0);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('저장 픽셀 좌표를 쓰지 않으면 ML Kit에 경로만 넘기고 EXIF용 파일을 읽지 않는다', () async {
    final file = _CountingFile();
    var recognitions = 0;
    const channel = MethodChannel('google_mlkit_text_recognizer');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'vision#startTextRecognizer') recognitions++;
      return {'text': '', 'blocks': []};
    });
    final service = OcrService();
    await IOOverrides.runZoned(() => service.recognizeFile('sample.jpg'), createFile: (_) => file);
    await service.close();
    expect(recognitions, 1);
    expect(file.reads, 0);
  }, skip: Platform.isIOS);
}
