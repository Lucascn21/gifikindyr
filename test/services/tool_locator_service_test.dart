import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';
import 'package:path/path.dart' as p;

final class _FakeProcessRunner implements ProcessRunner {
  _FakeProcessRunner(this._responses);

  final Map<String, ProcessResultData> _responses;

  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final key = '$executable ${arguments.join(' ')}';
    return _responses[key] ??
        const ProcessResultData(exitCode: 1, stdout: '', stderr: 'not found');
  }

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  group('ToolLocatorService', () {
    test('prefers manual override over PATH and OS fallback', () async {
      final runner = _FakeProcessRunner({
        'where yt-dlp.exe': const ProcessResultData(
          exitCode: 0,
          stdout: r'C:\bin\yt-dlp.exe',
          stderr: '',
        ),
        r'C:\custom\yt-dlp.exe --version': const ProcessResultData(
          exitCode: 0,
          stdout: '2026.12.01',
          stderr: '',
        ),
      });

      final locator = ToolLocatorService(
        processRunner: runner,
        isWindowsOverride: true,
        isMacOSOverride: false,
        environmentOverride: const {
          'LOCALAPPDATA': r'C:\Users\Test\AppData\Local',
        },
        fileExistsOverride: (path) async => path == r'C:\custom\yt-dlp.exe',
      );

      final status = await locator.locate(
        ExternalTool.ytDlp,
        manualOverride: r'C:\custom\yt-dlp.exe',
      );
      expect(status.isFound, isTrue);
      expect(status.source, ToolResolutionSource.override);
      expect(status.executablePath, r'C:\custom\yt-dlp.exe');
      expect(status.version, '2026.12.01');
    });

    test('falls back to OS directory when not in PATH', () async {
      const localAppData = r'C:\Users\Test\AppData\Local';
      final wingetExe = p.join(
        localAppData,
        'Microsoft',
        'WinGet',
        'Links',
        'ffmpeg.exe',
      );
      final runner = _FakeProcessRunner({
        '$wingetExe -version': const ProcessResultData(
          exitCode: 0,
          stdout: 'ffmpeg version 9.0.2',
          stderr: '',
        ),
      });

      final locator = ToolLocatorService(
        processRunner: runner,
        isWindowsOverride: true,
        isMacOSOverride: false,
        environmentOverride: const {'LOCALAPPDATA': localAppData},
        fileExistsOverride: (path) async => path == wingetExe,
      );

      final status = await locator.locate(ExternalTool.ffmpeg);
      expect(status.isFound, isTrue);
      expect(status.source, ToolResolutionSource.osFallback);
      expect(status.executablePath, wingetExe);
      expect(status.version, 'ffmpeg version 9.0.2');
    });

    test('returns missing status when binary is absent everywhere', () async {
      final locator = ToolLocatorService(
        processRunner: _FakeProcessRunner(const {}),
        isWindowsOverride: false,
        isMacOSOverride: true,
        environmentOverride: const {},
        fileExistsOverride: (_) async => false,
      );

      final status = await locator.locate(ExternalTool.ytDlp);
      expect(status.isFound, isFalse);
      expect(status.source, ToolResolutionSource.missing);
      expect(locator.installHint(ExternalTool.ytDlp), 'brew install yt-dlp');
    });

    test('flags yt-dlp versions older than 90 days as outdated', () {
      final locator = ToolLocatorService(
        processRunner: _FakeProcessRunner(const {}),
        clockOverride: () => DateTime.utc(2026, 12, 26),
      );
      expect(locator.isYtDlpVersionOutdated('2026.08.19'), isTrue);
      expect(locator.isYtDlpVersionOutdated('2026.11.20'), isFalse);
      expect(locator.isYtDlpVersionOutdated('custom-build'), isFalse);
    });

    test(
      'uses managed binary directory when absent from PATH and OS fallback',
      () async {
        const managedDir = r'C:\AppSupport\bin';
        final managedExe = p.join(managedDir, 'yt-dlp.exe');
        final locator = ToolLocatorService(
          processRunner: _FakeProcessRunner({
            '$managedExe --version': const ProcessResultData(
              exitCode: 0,
              stdout: '2026.12.22',
              stderr: '',
            ),
          }),
          isWindowsOverride: true,
          isMacOSOverride: false,
          environmentOverride: const {},
          fileExistsOverride: (path) async => path == managedExe,
        );

        final status = await locator.locate(
          ExternalTool.ytDlp,
          managedBinDir: managedDir,
        );
        expect(status.isFound, isTrue);
        expect(status.source, ToolResolutionSource.managed);
        expect(status.isOutdated, isFalse);
      },
    );
  });
}
