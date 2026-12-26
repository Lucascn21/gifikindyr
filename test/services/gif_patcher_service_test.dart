import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/services/gif_patcher_service.dart';

void main() {
  const patcher = GifPatcherService();

  group('GifPatcherService', () {
    test('patches trailing 0x3B byte to 0x21 for valid GIF89a', () {
      final input = Uint8List.fromList([
        0x47, 0x49, 0x46, 0x38, 0x39, 0x61, // GIF89a
        0x01, 0x00, 0x01, 0x00,
        0x3B,
      ]);

      final result = patcher.patchBytes(input);
      expect(result.patched, isTrue);
      expect(result.bytes.last, 0x21);
      // Original buffer stays untouched
      expect(input.last, 0x3B);
    });

    test('does not patch non-GIF data', () {
      final input = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x3B]);
      final result = patcher.patchBytes(input);
      expect(result.patched, isFalse);
      expect(result.bytes.last, 0x3B);
    });

    test('does not re-patch already patched GIF', () {
      final input = Uint8List.fromList([
        0x47,
        0x49,
        0x46,
        0x38,
        0x39,
        0x61,
        0x00,
        0x21,
      ]);
      final result = patcher.patchBytes(input);
      expect(result.patched, isFalse);
    });
  });
}
