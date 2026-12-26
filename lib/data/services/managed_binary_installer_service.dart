import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Result of an opt-in managed binary download & SHA-256 verification.
sealed class ManagedInstallResult {
  const ManagedInstallResult();
}

final class ManagedInstallSuccess extends ManagedInstallResult {
  const ManagedInstallSuccess({
    required this.executablePath,
    required this.sha256Hex,
  });

  final String executablePath;
  final String sha256Hex;
}

final class ManagedInstallFailure extends ManagedInstallResult {
  const ManagedInstallFailure(this.message);
  final String message;
}

/// Downloads official `yt-dlp` release binaries into an app-managed folder,
/// strictly verifying the published `SHA2-256SUMS` digest before moving into place.
///
/// Never uses sudo/admin privileges and never modifies the system `PATH`.
final class ManagedBinaryInstallerService {
  ManagedBinaryInstallerService({
    Future<List<int>> Function(Uri uri)? fetchBytesOverride,
    bool? isWindowsOverride,
    bool? isMacOSOverride,
    Future<int> Function(String executable, List<String> args)? chmodOverride,
  }) : _fetchBytes = fetchBytesOverride ?? _defaultFetchBytes,
       _isWindows = isWindowsOverride ?? Platform.isWindows,
       _isMacOS = isMacOSOverride ?? Platform.isMacOS,
       _runChmod = chmodOverride ?? _defaultChmod;

  static const String _releaseBase =
      'https://github.com/yt-dlp/yt-dlp/releases/latest/download';

  final Future<List<int>> Function(Uri uri) _fetchBytes;
  final bool _isWindows;
  final bool _isMacOS;
  final Future<int> Function(String executable, List<String> args) _runChmod;

  String get ytDlpAssetName {
    if (_isWindows) return 'yt-dlp.exe';
    if (_isMacOS) return 'yt-dlp_macos';
    return 'yt-dlp';
  }

  /// Parses a standard `SHA2-256SUMS` file and returns the lowercase hex digest
  /// for [assetName], or `null` if not found or malformed.
  String? parseChecksumForAsset(String sumsContent, String assetName) {
    final lines = const LineSplitter().convert(sumsContent);
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final hash = parts[0].toLowerCase();
      final name = parts[1].replaceFirst(RegExp(r'^\*'), '');
      if (name == assetName && RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
        return hash;
      }
    }
    return null;
  }

  /// Downloads `yt-dlp` and `SHA2-256SUMS`, verifies integrity, and atomically installs
  /// into [managedBinDir]. Temporary files are always deleted on failure.
  Future<ManagedInstallResult> installYtDlp(String managedBinDir) async {
    final asset = ytDlpAssetName;
    final targetName = _isWindows ? 'yt-dlp.exe' : 'yt-dlp';
    final targetDir = Directory(managedBinDir);
    await targetDir.create(recursive: true);

    final tmpPath = p.join(managedBinDir, '$targetName.download');
    final finalPath = p.join(managedBinDir, targetName);
    final tmpFile = File(tmpPath);

    try {
      final sumsBytes = await _fetchBytes(
        Uri.parse('$_releaseBase/SHA2-256SUMS'),
      );
      final sumsText = utf8.decode(sumsBytes, allowMalformed: true);
      final expectedHash = parseChecksumForAsset(sumsText, asset);
      if (expectedHash == null) {
        return ManagedInstallFailure(
          'Could not find a valid SHA-256 checksum for "$asset".',
        );
      }

      final binaryBytes = await _fetchBytes(Uri.parse('$_releaseBase/$asset'));
      if (binaryBytes.isEmpty) {
        return const ManagedInstallFailure('Downloaded file is empty.');
      }

      final actualHash = sha256.convert(binaryBytes).toString().toLowerCase();
      if (actualHash != expectedHash) {
        return const ManagedInstallFailure(
          'SHA-256 verification failed. The downloaded file was discarded.',
        );
      }

      await tmpFile.writeAsBytes(binaryBytes, flush: true);
      if (!_isWindows) {
        final code = await _runChmod('chmod', ['+x', '--', tmpPath]);
        if (code != 0) {
          return ManagedInstallFailure(
            'Failed to set executable permission (chmod exit $code).',
          );
        }
      }

      final finalFile = File(finalPath);
      final backupPath = '$finalPath.bak';
      final backupFile = File(backupPath);
      final hadExisting = await finalFile.exists();
      if (hadExisting) {
        if (await backupFile.exists()) await backupFile.delete();
        await finalFile.rename(backupPath);
      }
      try {
        await tmpFile.rename(finalPath);
        if (hadExisting && await backupFile.exists()) {
          await backupFile.delete();
        }
      } catch (e) {
        if (hadExisting && await backupFile.exists()) {
          await backupFile.rename(finalPath);
        }
        rethrow;
      }

      return ManagedInstallSuccess(
        executablePath: finalPath,
        sha256Hex: actualHash,
      );
    } catch (e) {
      return ManagedInstallFailure('Download failed: $e');
    } finally {
      if (await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {
          // Best-effort cleanup.
        }
      }
    }
  }

  static const int _maxDownloadBytes = 100 * 1024 * 1024;

  static Future<List<int>> _defaultFetchBytes(Uri uri) async {
    if (uri.scheme != 'https') {
      throw HttpException('Refusing non-HTTPS download', uri: uri);
    }
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    try {
      var currentUri = uri;
      HttpClientResponse? res;
      for (var redirects = 0; redirects < 5; redirects++) {
        final req = await client.getUrl(currentUri);
        req.followRedirects = false;
        req.headers.set(HttpHeaders.userAgentHeader, 'Gifikindyr/0.1.0');
        final candidate = await req.close();
        if (candidate.isRedirect) {
          final location = candidate.headers.value(HttpHeaders.locationHeader);
          if (location == null) {
            throw HttpException('Redirect missing Location', uri: currentUri);
          }
          final nextUri = currentUri.resolve(location);
          if (nextUri.scheme != 'https') {
            throw HttpException(
              'Refusing redirect to non-HTTPS URL',
              uri: nextUri,
            );
          }
          await candidate.drain<void>();
          currentUri = nextUri;
          continue;
        }
        res = candidate;
        break;
      }
      if (res == null) {
        throw HttpException('Too many redirects', uri: uri);
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}', uri: currentUri);
      }
      final chunks = <int>[];
      await for (final data in res) {
        if (chunks.length + data.length > _maxDownloadBytes) {
          throw HttpException('Download exceeded size limit', uri: currentUri);
        }
        chunks.addAll(data);
      }
      return chunks;
    } finally {
      client.close(force: true);
    }
  }

  static Future<int> _defaultChmod(String exe, List<String> args) async {
    final res = await Process.run(exe, args, runInShell: false);
    return res.exitCode;
  }
}
