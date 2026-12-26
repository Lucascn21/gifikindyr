import 'dart:io';
import 'dart:typed_data';

/// Applies Steam's trailing-byte patch (`0x3B` -> `0x21`) on valid GIF files
/// to prevent cropping/black-border artifacts in long profile showcases.
final class GifPatcherService {
  const GifPatcherService();

  static const int gifTrailer = 0x3B;
  static const int steamPatchedTrailer = 0x21;

  /// Pure byte transformation; returns a patched copy only if valid GIF ending in `0x3B`.
  ({Uint8List bytes, bool patched}) patchBytes(Uint8List input) {
    if (!_isGifHeader(input) || input.last != gifTrailer) {
      return (bytes: input, patched: false);
    }
    final copy = Uint8List.fromList(input);
    copy[copy.length - 1] = steamPatchedTrailer;
    return (bytes: copy, patched: true);
  }

  Future<bool> patchFile(String filePath) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final result = patchBytes(bytes);
    if (result.patched) {
      final tmpFile = File('$filePath.tmp');
      await tmpFile.writeAsBytes(result.bytes, flush: true);
      await tmpFile.rename(filePath);
    }
    return result.patched;
  }

  bool _isGifHeader(Uint8List bytes) {
    if (bytes.length < 7) return false;
    // "GIF87a" or "GIF89a"
    final isGif =
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38 &&
        (bytes[4] == 0x37 || bytes[4] == 0x39) &&
        bytes[5] == 0x61;
    return isGif;
  }
}
