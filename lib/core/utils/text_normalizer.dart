/// 좁은 단어 간격 표시 글자 (U+2009 THIN SPACE). OCR이 밑줄을 놓쳐 공백으로 읽은 자리일 수 있다는 표시다.
/// 파서가 값을 정리할 때 이름이면 `_`, 비밀번호면 빈 문자로 바꾼다. 결과 값에는 남지 않는다.
const gapMarker = '\u2009';

/// OCR이 자주 만들어내는 비ASCII 변형을 되돌린다.
///
/// WPA 비밀번호는 ASCII만 허용되므로, 전각 문자나 특수 대시/따옴표는 안내문의
/// 글꼴 때문에 생긴 오인식일 뿐 실제 값일 수 없다. 이 변환은 뜻이 하나로
/// 정해지는 문자만 다루고, 대소문자나 특수문자 자체는 바꾸지 않는다.
String normalizeOcrText(String text) {
  // 글자별 신뢰도를 대조할 때 ASCII 한 글자마다 버퍼를 만들 필요가 없다.
  if (text.length == 1 && text.codeUnitAt(0) < 0x80) return text;
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    // 전각 ASCII (！ ～ ) → 반각
    if (rune >= 0xFF01 && rune <= 0xFF5E) {
      buffer.writeCharCode(rune - 0xFF01 + 0x21);
      continue;
    }
    switch (rune) {
      // İ (점 있는 대문자 I): 가운데만 소문자인 "GiGA"처럼 키가 큰 i를 OCR이 이렇게 읽는다.
      // 점이 있으니 소문자 i다. 한국 안내문에 터키어 İ가 실제로 쓰일 일은 없다.
      case 0x0130:
        buffer.write('i');
      case 0x3000: // 전각 공백
      case 0x00A0: // NBSP
        buffer.write(' ');
      case 0x200B: // zero width space
      case 0x200C:
      case 0x200D:
      case 0xFEFF:
        break;
      case 0x2010: // ‐ hyphen
      case 0x2011: // ‑ non-breaking hyphen
      case 0x2012: // ‒ figure dash
      case 0x2013: // – en dash
      case 0x2014: // — em dash
      case 0x2015: // ― horizontal bar
      case 0x2212: // − minus sign
        buffer.write('-');
      case 0x2018: // ‘
      case 0x2019: // ’
      case 0x02BC: // ʼ
        buffer.write("'");
      case 0x201C: // “
      case 0x201D: // ”
        buffer.write('"');
      case 0x2026: // …
        buffer.write('...');
      // 한국어 인식기가 기호를 한글 자모/한자로 읽는 경우. 이 글자들은 SSID/비밀번호에 쓰일 수 없다.
      case 0x3161: // ㅡ
      case 0x4E00: // 一
      case 0x30FC: // ー
        buffer.write('-');
      case 0x3163: // ㅣ
      case 0x4E28: // 丨
        buffer.write('l');
      case 0x3007: // 〇
      case 0x25CB: // ○
        buffer.write('0');
      case 0x301C: // 〜
      case 0x223C: // ∼
        buffer.write('~');
      case 0x4E95: // 井
        buffer.write('#');
      case 0x00A9: // ©
        buffer.write('@');
      default:
        buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
