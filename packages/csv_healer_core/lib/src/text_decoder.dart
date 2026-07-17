import 'dart:convert';

import 'models.dart';

class DecodedCsvText {
  const DecodedCsvText({
    required this.text,
    required this.encoding,
    required this.hasPossibleIssues,
  });

  final String text;
  final CsvTextEncoding encoding;
  final bool hasPossibleIssues;
}

class CsvTextDecoder {
  const CsvTextDecoder();

  DecodedCsvText decode(List<int> bytes) {
    final hasBom =
        bytes.length >= 3 &&
        bytes[0] == 0xef &&
        bytes[1] == 0xbb &&
        bytes[2] == 0xbf;
    final content = hasBom ? bytes.sublist(3) : bytes;

    try {
      final text = utf8.decode(content, allowMalformed: false);
      return DecodedCsvText(
        text: text,
        encoding: hasBom ? CsvTextEncoding.utf8Bom : CsvTextEncoding.utf8,
        hasPossibleIssues: text.contains('\uFFFD'),
      );
    } on FormatException {
      final decoded = _decodeWindows1252(content);
      return DecodedCsvText(
        text: decoded.text,
        encoding: CsvTextEncoding.windows1252,
        hasPossibleIssues: decoded.hasUndefinedBytes,
      );
    }
  }

  _Windows1252Result _decodeWindows1252(List<int> bytes) {
    final buffer = StringBuffer();
    var hasUndefinedBytes = false;
    for (final byte in bytes) {
      if (byte < 0x80 || byte >= 0xa0) {
        buffer.writeCharCode(byte);
        continue;
      }
      final codePoint = _windows1252Controls[byte];
      if (codePoint == null) {
        hasUndefinedBytes = true;
        buffer.write('\uFFFD');
      } else {
        buffer.writeCharCode(codePoint);
      }
    }
    return _Windows1252Result(buffer.toString(), hasUndefinedBytes);
  }
}

class _Windows1252Result {
  const _Windows1252Result(this.text, this.hasUndefinedBytes);

  final String text;
  final bool hasUndefinedBytes;
}

const _windows1252Controls = <int, int>{
  0x80: 0x20ac,
  0x82: 0x201a,
  0x83: 0x0192,
  0x84: 0x201e,
  0x85: 0x2026,
  0x86: 0x2020,
  0x87: 0x2021,
  0x88: 0x02c6,
  0x89: 0x2030,
  0x8a: 0x0160,
  0x8b: 0x2039,
  0x8c: 0x0152,
  0x8e: 0x017d,
  0x91: 0x2018,
  0x92: 0x2019,
  0x93: 0x201c,
  0x94: 0x201d,
  0x95: 0x2022,
  0x96: 0x2013,
  0x97: 0x2014,
  0x98: 0x02dc,
  0x99: 0x2122,
  0x9a: 0x0161,
  0x9b: 0x203a,
  0x9c: 0x0153,
  0x9e: 0x017e,
  0x9f: 0x0178,
};
