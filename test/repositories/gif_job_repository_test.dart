import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/repositories/gif_job_repository.dart';
import 'package:gifikindyr/data/repositories/tool_repository.dart';
import 'package:gifikindyr/data/services/ffmpeg_service.dart';
import 'package:gifikindyr/data/services/gif_patcher_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';
import 'package:gifikindyr/domain/events/pipeline_event.dart';
import 'package:gifikindyr/domain/models/clip_request.dart';
import 'package:gifikindyr/domain/models/steam_preset.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';
import 'package:path/path.dart' as p;

final class _FakeRunningProcess implements RunningProcess {
  @override
  Stream<String> get outputLines => const Stream.empty();

  @override
  Future<int> get exitCode async => 0;

  @override
  void kill() {}
}

final class _ScriptedProcessRunner implements ProcessRunner {
  _ScriptedProcessRunner({required this.onStart});

  final Future<RunningProcess> Function(String exe, List<String> args) onStart;

  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    if (executable == 'where' || executable == 'which') {
      return const ProcessResultData(exitCode: 1, stdout: '', stderr: '');
    }
    return const ProcessResultData(exitCode: 0, stdout: '6.0', stderr: '');
  }

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) => onStart(executable, arguments);
}

void main() {
  late Directory tempDir;
  late String fakeFfmpeg;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gifikindyr_repo_test_');
    fakeFfmpeg = p.join(tempDir.path, 'ffmpeg');
    await File(fakeFfmpeg).writeAsString('stub');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<ToolRepository> makeToolRepo(
    ProcessRunner runner, {
    bool withFfmpeg = true,
  }) async {
    final repo = ToolRepository(
      locator: ToolLocatorService(
        processRunner: runner,
        fileExistsOverride: (path) async => withFfmpeg && path == fakeFfmpeg,
      ),
      processRunner: runner,
      ytDlpService: const YtDlpService(),
      managedBinDirProvider: () async => p.join(tempDir.path, 'empty_bin'),
    );
    if (withFfmpeg) {
      await repo.setOverride(ExternalTool.ffmpeg, fakeFfmpeg);
    }
    return repo;
  }

  ClipRequest localRequest({
    String outputName = 'demo',
    bool applySteamPatch = true,
  }) {
    return ClipRequest(
      source: const LocalVideoClipSource('/video/input.mp4'),
      start: Duration.zero,
      end: const Duration(seconds: 4),
      fps: 18,
      preset: SteamPreset.artworkMain,
      customWidth: 506,
      outputDir: tempDir.path,
      outputName: outputName,
      applySteamPatch: applySteamPatch,
    );
  }

  group('GifJobRepository', () {
    test('emits PipelineFailed when ffmpeg is missing', () async {
      final runner = _ScriptedProcessRunner(
        onStart: (_, _) async => _FakeRunningProcess(),
      );
      final repo = GifJobRepository(
        toolRepository: await makeToolRepo(runner, withFfmpeg: false),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        ffmpegService: const FfmpegService(),
        gifPatcherService: const GifPatcherService(),
      );

      final events = await repo
          .run(localRequest(), tempDir: tempDir.path)
          .toList();
      expect(events.single, isA<PipelineFailed>());
      expect(
        (events.single as PipelineFailed).message,
        contains('ffmpeg was not found'),
      );
    });

    test('sanitizes Windows reserved names and patches GIF trailer', () async {
      final runner = _ScriptedProcessRunner(
        onStart: (exe, args) async {
          await File(
            args.last,
          ).writeAsBytes([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x00, 0x3B]);
          return _FakeRunningProcess();
        },
      );
      final repo = GifJobRepository(
        toolRepository: await makeToolRepo(runner),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        ffmpegService: const FfmpegService(),
        gifPatcherService: const GifPatcherService(),
      );

      final events = await repo
          .run(localRequest(outputName: 'CON'), tempDir: tempDir.path)
          .toList();

      final completed = events.whereType<PipelineCompleted>().single;
      expect(p.basename(completed.outputPath), 'CON_gif.gif');
      expect(completed.steamPatchApplied, isTrue);
      final bytes = await File(completed.outputPath).readAsBytes();
      expect(bytes.last, GifPatcherService.steamPatchedTrailer);
    });

    test('emits PipelineDraftReady for draft runs', () async {
      final runner = _ScriptedProcessRunner(
        onStart: (exe, args) async {
          await File(
            args.last,
          ).writeAsBytes([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x3B]);
          return _FakeRunningProcess();
        },
      );
      final repo = GifJobRepository(
        toolRepository: await makeToolRepo(runner),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        ffmpegService: const FfmpegService(),
        gifPatcherService: const GifPatcherService(),
      );

      final events = await repo
          .run(localRequest(), tempDir: tempDir.path, isDraft: true)
          .toList();

      expect(events.whereType<PipelineDraftReady>(), hasLength(1));
      expect(events.whereType<PipelineCompleted>(), isEmpty);
    });

    test('emits PipelineFailed when yt-dlp is missing for YouTube', () async {
      final runner = _ScriptedProcessRunner(
        onStart: (_, _) async => _FakeRunningProcess(),
      );
      final repo = GifJobRepository(
        toolRepository: await makeToolRepo(runner),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
        ffmpegService: const FfmpegService(),
        gifPatcherService: const GifPatcherService(),
      );

      final ytRequest = ClipRequest(
        source: const YoutubeClipSource('https://www.youtube.com/watch?v=abc'),
        start: Duration.zero,
        end: const Duration(seconds: 4),
        fps: 18,
        preset: SteamPreset.artworkMain,
        customWidth: 506,
        outputDir: tempDir.path,
        outputName: 'demo',
      );

      final events = await repo.run(ytRequest, tempDir: tempDir.path).toList();
      expect(events.single, isA<PipelineFailed>());
      expect(
        (events.single as PipelineFailed).message,
        contains('yt-dlp was not found'),
      );
    });
  });
}
