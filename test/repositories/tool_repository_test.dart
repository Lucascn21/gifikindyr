import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/repositories/tool_repository.dart';
import 'package:gifikindyr/data/services/managed_binary_installer_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';
import 'package:path/path.dart' as p;

final class _FakeProcessRunner implements ProcessRunner {
  _FakeProcessRunner({this.onRun});

  final Future<ProcessResultData> Function(String exe, List<String> args)?
  onRun;
  final List<(String exe, List<String> args)> calls = [];

  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    calls.add((executable, arguments));
    if (onRun != null) return onRun!(executable, arguments);
    return const ProcessResultData(exitCode: 1, stdout: '', stderr: '');
  }

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) => throw UnimplementedError();
}

void main() {
  late Directory tempDir;
  late String fakeFfmpeg;
  late String fakeYtDlp;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gifikindyr_tool_repo_');
    fakeFfmpeg = p.join(tempDir.path, 'ffmpeg');
    fakeYtDlp = p.join(tempDir.path, 'yt-dlp');
    await File(fakeFfmpeg).writeAsString('stub');
    await File(fakeYtDlp).writeAsString('stub');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ToolRepository', () {
    test('updateYtDlp returns exitCode 1 when yt-dlp is missing', () async {
      final runner = _FakeProcessRunner();
      final repo = ToolRepository(
        locator: ToolLocatorService(
          processRunner: runner,
          fileExistsOverride: (_) async => false,
        ),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        managedBinDirProvider: () async => p.join(tempDir.path, 'empty_bin'),
      );

      final res = await repo.updateYtDlp();
      expect(res.exitCode, 1);
      expect(res.stderr, contains('not available'));
    });

    test('updateYtDlp catches ProcessException safely', () async {
      final runner = _FakeProcessRunner(
        onRun: (exe, args) async {
          if (args.contains('-U')) throw Exception('boom');
          return const ProcessResultData(
            exitCode: 0,
            stdout: '2026.12.01',
            stderr: '',
          );
        },
      );
      final repo = ToolRepository(
        locator: ToolLocatorService(
          processRunner: runner,
          fileExistsOverride: (path) async => path == fakeYtDlp,
        ),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        managedBinDirProvider: () async => p.join(tempDir.path, 'empty_bin'),
      );
      await repo.setOverride(ExternalTool.ytDlp, fakeYtDlp);

      final res = await repo.updateYtDlp();
      expect(res.exitCode, 1);
      expect(res.stderr, contains('Failed to run yt-dlp update'));
    });

    test('setOverride stores and clears manual override path', () async {
      final runner = _FakeProcessRunner();
      final repo = ToolRepository(
        locator: ToolLocatorService(
          processRunner: runner,
          fileExistsOverride: (path) async => path == fakeFfmpeg,
        ),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        managedBinDirProvider: () async => p.join(tempDir.path, 'empty_bin'),
      );

      final saved = await repo.setOverride(
        ExternalTool.ffmpeg,
        '  $fakeFfmpeg  ',
      );
      expect(saved.isFound, isTrue);
      expect(repo.overrideFor(ExternalTool.ffmpeg), fakeFfmpeg);

      await repo.setOverride(ExternalTool.ffmpeg, '   ');
      expect(repo.overrideFor(ExternalTool.ffmpeg), isNull);
    });

    test('installManagedYtDlp installs when SHA-256 matches', () async {
      final runner = _FakeProcessRunner();
      final payload = utf8.encode('fake-yt-dlp-binary');
      final hash = sha256.convert(payload).toString();
      final isWin = Platform.isWindows;
      final asset = isWin ? 'yt-dlp.exe' : 'yt-dlp';
      final installer = ManagedBinaryInstallerService(
        isWindowsOverride: isWin,
        chmodOverride: (_, _) async => 0,
        fetchBytesOverride: (uri) async {
          if (uri.path.endsWith('SHA2-256SUMS')) {
            return utf8.encode('$hash  $asset\n');
          }
          return payload;
        },
      );
      final repo = ToolRepository(
        locator: ToolLocatorService(
          processRunner: runner,
          fileExistsOverride: (path) async => File(path).existsSync(),
        ),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        installer: installer,
        managedBinDirProvider: () async => p.join(tempDir.path, 'managed'),
      );

      final res = await repo.installManagedYtDlp();
      expect(res, isA<ManagedInstallSuccess>());
      expect(
        await File(p.join(tempDir.path, 'managed', asset)).exists(),
        isTrue,
      );
    });
  });
}
