import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/repositories/tool_repository.dart';
import 'package:gifikindyr/data/services/managed_binary_installer_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/settings_storage_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';
import 'package:gifikindyr/ui/settings/settings_viewmodel.dart';
import 'package:path/path.dart' as p;

final class _StubRunner implements ProcessRunner {
  int updateExitCode = 0;

  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    if (executable == 'where' || executable == 'which') {
      return const ProcessResultData(exitCode: 1, stdout: '', stderr: '');
    }
    if (arguments.contains('-U')) {
      return ProcessResultData(
        exitCode: updateExitCode,
        stdout: 'ok',
        stderr: '',
      );
    }
    return const ProcessResultData(
      exitCode: 0,
      stdout: '2026.12.01',
      stderr: '',
    );
  }

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) => throw UnimplementedError();
}

final class _FakeStorage extends SettingsStorageService {
  AppPreferences stored = const AppPreferences();

  @override
  Future<AppPreferences> load() async => stored;

  @override
  Future<void> save(AppPreferences prefs) async {
    stored = prefs;
  }
}

void main() {
  late Directory tempDir;
  late String fakeFfmpeg;
  late String fakeYtDlp;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gifikindyr_settings_vm_');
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

  ToolRepository makeRepo(
    ProcessRunner runner, {
    ManagedBinaryInstallerService? installer,
  }) {
    return ToolRepository(
      locator: ToolLocatorService(
        processRunner: runner,
        environmentOverride: const {},
        fileExistsOverride: (path) async => File(path).existsSync(),
      ),
      processRunner: runner,
      ytDlpService: const YtDlpService(),
      installer: installer,
      managedBinDirProvider: () async => p.join(tempDir.path, 'managed'),
    );
  }

  group('SettingsViewModel', () {
    test('refresh populates tool statuses from stored overrides', () async {
      final storage = _FakeStorage()
        ..stored = AppPreferences(
          toolOverrides: {
            ExternalTool.ffmpeg: fakeFfmpeg,
            ExternalTool.ytDlp: fakeYtDlp,
          },
        );
      final vm = SettingsViewModel(
        toolRepository: makeRepo(_StubRunner()),
        storageService: storage,
      );
      addTearDown(vm.dispose);

      await vm.refresh();
      expect(vm.isFfmpegReady, isTrue);
      expect(vm.isYtDlpReady, isTrue);
      expect(vm.isLoading, isFalse);
    });

    test('setManualOverride updates status and message', () async {
      final vm = SettingsViewModel(
        toolRepository: makeRepo(_StubRunner()),
        storageService: _FakeStorage(),
      );
      addTearDown(vm.dispose);

      await vm.setManualOverride(ExternalTool.ffmpeg, fakeFfmpeg);
      expect(vm.statusMessage, 'ffmpeg path saved.');

      await vm.setManualOverride(
        ExternalTool.ffmpeg,
        p.join(tempDir.path, 'nonexistent'),
      );
      expect(vm.statusMessage, 'No valid executable found at that path.');
    });

    test('updateYtDlp and downloadManagedYtDlp report outcomes', () async {
      final runner = _StubRunner();
      final payload = utf8.encode('bin');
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
      final repo = makeRepo(runner, installer: installer);
      await repo.setOverride(ExternalTool.ytDlp, fakeYtDlp);
      final vm = SettingsViewModel(toolRepository: repo);
      addTearDown(vm.dispose);

      await vm.updateYtDlp();
      expect(vm.statusMessage, 'yt-dlp is up to date.');

      runner.updateExitCode = 2;
      await vm.updateYtDlp();
      expect(vm.statusMessage, 'Update failed (exit code 2).');

      await vm.downloadManagedYtDlp();
      expect(vm.statusMessage, contains('SHA-256 ${hash.substring(0, 12)}'));
    });

    test('safe when disposed before async operation completes', () async {
      final vm = SettingsViewModel(toolRepository: makeRepo(_StubRunner()));
      final future = vm.refresh();
      vm.dispose();
      await future;
    });
  });
}
