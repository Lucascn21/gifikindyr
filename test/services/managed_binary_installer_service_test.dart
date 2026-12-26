import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:gifikindyr/data/services/managed_binary_installer_service.dart';

void main() {
  group('ManagedBinaryInstallerService', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('gifikindyr_installer_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('parses SHA2-256SUMS entry ignoring leading asterisk', () {
      final installer = ManagedBinaryInstallerService(
        isWindowsOverride: true,
        isMacOSOverride: false,
      );
      final fakeHash = 'a' * 64;
      final sums =
          '''
$fakeHash  yt-dlp
${'b' * 64} *yt-dlp.exe
''';

      expect(installer.parseChecksumForAsset(sums, 'yt-dlp.exe'), 'b' * 64);
      expect(installer.parseChecksumForAsset(sums, 'missing.exe'), isNull);
    });

    test(
      'installs binary atomically when SHA-256 matches and runs chmod on Unix',
      () async {
        final payload = utf8.encode('#!/bin/sh\necho ok\n');
        final digest = sha256.convert(payload).toString();
        final chmodCalls = <List<String>>[];

        final installer = ManagedBinaryInstallerService(
          isWindowsOverride: false,
          isMacOSOverride: true,
          fetchBytesOverride: (uri) async {
            if (uri.path.endsWith('SHA2-256SUMS')) {
              return utf8.encode('$digest  yt-dlp_macos\n');
            }
            return payload;
          },
          chmodOverride: (exe, args) async {
            chmodCalls.add([exe, ...args]);
            return 0;
          },
        );

        final result = await installer.installYtDlp(tempDir.path);
        expect(result, isA<ManagedInstallSuccess>());
        final ok = result as ManagedInstallSuccess;
        expect(ok.sha256Hex, digest);
        expect(await File(ok.executablePath).exists(), isTrue);
        expect(chmodCalls, hasLength(1));
        expect(chmodCalls.first.first, 'chmod');
        expect(chmodCalls.first[1], '+x');
        expect(
          await File(p.join(tempDir.path, 'yt-dlp.download')).exists(),
          isFalse,
        );
      },
    );

    test(
      'rejects mismatched SHA-256 and leaves no corrupt file behind',
      () async {
        final badPayload = utf8.encode('tampered binary');
        final wrongHash = '0' * 64;

        final installer = ManagedBinaryInstallerService(
          isWindowsOverride: true,
          isMacOSOverride: false,
          fetchBytesOverride: (uri) async {
            if (uri.path.endsWith('SHA2-256SUMS')) {
              return utf8.encode('$wrongHash  yt-dlp.exe\n');
            }
            return badPayload;
          },
        );

        final result = await installer.installYtDlp(tempDir.path);
        expect(result, isA<ManagedInstallFailure>());
        expect((result as ManagedInstallFailure).message, contains('SHA-256'));
        expect(
          await File(p.join(tempDir.path, 'yt-dlp.exe')).exists(),
          isFalse,
        );
        expect(
          await File(p.join(tempDir.path, 'yt-dlp.exe.download')).exists(),
          isFalse,
        );
      },
    );

    test('fails cleanly when checksum entry is missing', () async {
      final installer = ManagedBinaryInstallerService(
        isWindowsOverride: true,
        isMacOSOverride: false,
        fetchBytesOverride: (_) async => utf8.encode('${'c' * 64}  other\n'),
      );

      final result = await installer.installYtDlp(tempDir.path);
      expect(result, isA<ManagedInstallFailure>());
      expect((result as ManagedInstallFailure).message, contains('checksum'));
    });

    test('fails cleanly when downloaded payload is empty', () async {
      final installer = ManagedBinaryInstallerService(
        isWindowsOverride: true,
        isMacOSOverride: false,
        fetchBytesOverride: (uri) async {
          if (uri.path.endsWith('SHA2-256SUMS')) {
            return utf8.encode('${'d' * 64}  yt-dlp.exe\n');
          }
          return const <int>[];
        },
      );

      final result = await installer.installYtDlp(tempDir.path);
      expect(result, isA<ManagedInstallFailure>());
      expect((result as ManagedInstallFailure).message, contains('empty'));
    });
  });
}
