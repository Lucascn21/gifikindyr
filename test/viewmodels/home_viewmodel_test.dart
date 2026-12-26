import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/repositories/gif_job_repository.dart';
import 'package:gifikindyr/data/repositories/tool_repository.dart';
import 'package:gifikindyr/data/services/ffmpeg_service.dart';
import 'package:gifikindyr/data/services/gif_patcher_service.dart';
import 'package:gifikindyr/data/services/media_probe_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';
import 'package:gifikindyr/domain/events/pipeline_event.dart';
import 'package:gifikindyr/domain/models/clip_request.dart';
import 'package:gifikindyr/domain/models/steam_preset.dart';
import 'package:gifikindyr/ui/home/home_viewmodel.dart';

final class _NoopRunner implements ProcessRunner {
  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async => const ProcessResultData(exitCode: 1, stdout: '', stderr: '');

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) {
    throw UnimplementedError();
  }
}

final class _FakeProbeService extends MediaProbeService {
  _FakeProbeService({
    required super.processRunner,
    required super.toolRepository,
  });

  @override
  Future<MediaProbeResult?> probe(
    ClipSource source, {
    String? browserCookies,
    String? tempDir,
    Duration previewAt = Duration.zero,
  }) async => const MediaProbeResult(
    duration: Duration(seconds: 120),
    title: 'Sample video',
  );
}

final class _FakeGifJobRepository extends GifJobRepository {
  _FakeGifJobRepository()
    : super(
        toolRepository: ToolRepository(
          locator: ToolLocatorService(processRunner: _NoopRunner()),
          processRunner: _NoopRunner(),
          ytDlpService: const YtDlpService(),
        ),
        processRunner: _NoopRunner(),
        ytDlpService: const YtDlpService(),
        ffmpegService: const FfmpegService(),
        gifPatcherService: const GifPatcherService(),
      );

  bool cancelled = false;
  StreamController<PipelineEvent>? controller;

  @override
  void cancel() {
    cancelled = true;
    unawaited(controller?.close());
  }

  @override
  Stream<PipelineEvent> run(
    ClipRequest request, {
    required String tempDir,
    bool isDraft = false,
    void Function(String line)? onLog,
  }) {
    controller = StreamController<PipelineEvent>();
    scheduleMicrotask(() async {
      onLog?.call('line 1');
      controller?.add(const PipelineDownloading(progress: 0.5));
      controller?.add(const PipelineEncoding(progress: 0.8));
      controller?.add(
        const PipelineCompleted(
          outputPath: '/tmp/out.gif',
          sizeBytes: 2 * 1024 * 1024,
          exceedsSteamLimit: false,
          steamPatchApplied: true,
        ),
      );
      await controller?.close();
    });
    return controller!.stream;
  }
}

void main() {
  group('parseClipTimestamp', () {
    test('parses SS, MM:SS and HH:MM:SS and rejects invalid inputs', () {
      expect(parseClipTimestamp('12'), const Duration(seconds: 12));
      expect(
        parseClipTimestamp('1:56'),
        const Duration(minutes: 1, seconds: 56),
      );
      expect(
        parseClipTimestamp('01:02:03'),
        const Duration(hours: 1, minutes: 2, seconds: 3),
      );
      expect(parseClipTimestamp('1:99'), isNull);
      expect(parseClipTimestamp('abc'), isNull);
      expect(parseClipTimestamp(''), isNull);
    });
  });

  group('HomeViewModel', () {
    test('validates URL, time range, and output dir', () {
      final vm = HomeViewModel(
        gifJobRepository: _FakeGifJobRepository(),
        tempDirProvider: () async => '/tmp',
      );
      addTearDown(vm.dispose);

      expect(vm.buildValidatedRequest(), isNull);
      expect(vm.validationError, contains('URL'));

      vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
      vm.setStartText('00:10');
      vm.setEndText('00:05');
      expect(vm.buildValidatedRequest(), isNull);
      expect(vm.validationError, contains('greater'));

      vm.setEndText('00:15');
      expect(vm.buildValidatedRequest(), isNull);
      expect(vm.validationError, contains('output folder'));

      vm.setOutputDir('/tmp/out');
      final req = vm.buildValidatedRequest();
      expect(req, isNotNull);
      expect(req!.effectiveWidth, SteamPreset.artworkMain.width);
    });

    test('emits completed state and logs through pipeline lifecycle', () async {
      final repo = _FakeGifJobRepository();
      final vm = HomeViewModel(
        gifJobRepository: repo,
        tempDirProvider: () async => '/tmp',
      );
      addTearDown(vm.dispose);

      vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
      vm.setOutputDir('/tmp/out');

      await vm.start();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(vm.pipelineState.value, isA<PipelineCompleted>());
      expect(vm.logs.value, contains('line 1'));
    });

    test('cancels active run cleanly', () {
      final repo = _FakeGifJobRepository();
      final vm = HomeViewModel(
        gifJobRepository: repo,
        tempDirProvider: () async => '/tmp',
      );
      addTearDown(vm.dispose);

      vm.cancel();
      expect(repo.cancelled, isTrue);
      expect(vm.pipelineState.value, isA<PipelineCancelled>());
    });

    test('marks draft preview outdated when start or end changes', () {
      final vm = HomeViewModel(
        gifJobRepository: _FakeGifJobRepository(),
        tempDirProvider: () async => '/tmp',
      );
      addTearDown(vm.dispose);

      vm.setStartText('01:00');
      vm.setEndText('01:15');
      vm.pipelineState.value = const PipelineDraftReady(
        draftPath: '/tmp/draft.gif',
        width: 320,
        fps: 8,
        start: Duration(minutes: 1),
        end: Duration(minutes: 1, seconds: 15),
      );
      expect(vm.isDraftOutdated, isFalse);

      // Any change to end (even beyond 15s) invalidates the preview.
      vm.setEndText('01:20');
      expect(vm.isDraftOutdated, isTrue);

      vm.setEndText('01:15');
      expect(vm.isDraftOutdated, isFalse);

      // Moving start invalidates the preview.
      vm.setStartText('01:01');
      expect(vm.isDraftOutdated, isTrue);
    });

    test(
      'validates trim range against sourceDuration and enforces 1s gap',
      () async {
        final runner = _NoopRunner();
        final tools = ToolRepository(
          locator: ToolLocatorService(processRunner: runner),
          processRunner: runner,
          ytDlpService: const YtDlpService(),
        );
        final vm = HomeViewModel(
          gifJobRepository: _FakeGifJobRepository(),
          probeService: _FakeProbeService(
            processRunner: runner,
            toolRepository: tools,
          ),
          tempDirProvider: () async => '/tmp',
        );
        addTearDown(vm.dispose);

        vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
        await vm.probeSourceDuration(); // 120s duration

        vm.setStartText('01:00');
        vm.setEndText('00:50');
        expect(vm.isTrimValid, isFalse);
        expect(vm.canPreview, isFalse);

        vm.setStartText('01:00');
        vm.setEndText('05:00');
        expect(vm.isTrimValid, isFalse);
        expect(vm.canPreview, isFalse);

        vm.setTrimRangeSeconds(15, 15);
        expect(vm.startText, '00:15');
        expect(vm.endText, '00:16');
        expect(vm.isTrimValid, isTrue);
      },
    );

    test('disables Preview when trim matches existing preview', () async {
      final runner = _NoopRunner();
      final tools = ToolRepository(
        locator: ToolLocatorService(processRunner: runner),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
      );
      final vm = HomeViewModel(
        gifJobRepository: _FakeGifJobRepository(),
        probeService: _FakeProbeService(
          processRunner: runner,
          toolRepository: tools,
        ),
        tempDirProvider: () async => '/tmp',
      );
      addTearDown(vm.dispose);

      expect(vm.canPreview, isFalse);
      vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
      expect(vm.canPreview, isFalse);

      await vm.probeSourceDuration();
      expect(vm.isSourceLoaded, isTrue);
      expect(vm.canPreview, isTrue);

      vm.setStartText('01:00');
      vm.setEndText('01:05');
      vm.pipelineState.value = const PipelineDraftReady(
        draftPath: '/tmp/draft.gif',
        width: 320,
        fps: 8,
        start: Duration(minutes: 1),
        end: Duration(minutes: 1, seconds: 5),
      );
      expect(vm.canPreview, isFalse);

      vm.setStartText('01:01');
      expect(vm.canPreview, isTrue);
    });

    test(
      'preserves trim state independently when switching YouTube and Local',
      () {
        final vm = HomeViewModel(
          gifJobRepository: _FakeGifJobRepository(),
          tempDirProvider: () async => '/tmp',
        );
        addTearDown(vm.dispose);

        vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
        vm.setStartText('01:02');
        vm.setEndText('01:12');

        vm.setInputMode(InputMode.localFile);
        expect(vm.startText, '00:00');
        expect(vm.endText, '00:05');

        vm.setStartText('00:10');
        vm.setEndText('00:20');

        vm.setInputMode(InputMode.youtube);
        expect(vm.startText, '01:02');
        expect(vm.endText, '01:12');
      },
    );
  });
}
