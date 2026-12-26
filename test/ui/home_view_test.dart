import 'package:flutter/material.dart';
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
import 'package:gifikindyr/ui/home/home_view.dart';
import 'package:gifikindyr/ui/home/home_viewmodel.dart';
import 'package:gifikindyr/ui/home/widgets/gif_preview_card.dart';

final class _StubRunner implements ProcessRunner {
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

HomeViewModel _createTestViewModel({MediaProbeService? probeService}) {
  final runner = _StubRunner();
  const yt = YtDlpService();
  final tools = ToolRepository(
    locator: ToolLocatorService(processRunner: runner),
    processRunner: runner,
    ytDlpService: yt,
  );
  final repo = GifJobRepository(
    toolRepository: tools,
    processRunner: runner,
    ytDlpService: yt,
    ffmpegService: const FfmpegService(),
    gifPatcherService: const GifPatcherService(),
  );
  return HomeViewModel(
    gifJobRepository: repo,
    probeService: probeService,
    tempDirProvider: () async => '/tmp',
  );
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

void main() {
  testWidgets('HomeView hides Trim/Export until source is loaded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1120, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final runner = _StubRunner();
    final tools = ToolRepository(
      locator: ToolLocatorService(processRunner: runner),
      processRunner: runner,
      ytDlpService: const YtDlpService(),
    );
    final vm = _createTestViewModel(
      probeService: _FakeProbeService(
        processRunner: runner,
        toolRepository: tools,
      ),
    );
    addTearDown(vm.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeView(viewModel: vm)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export GIF'), findsNothing);
    expect(find.text('Preview'), findsNothing);
    expect(find.text('Load'), findsOneWidget);

    vm.setUrl('https://www.youtube.com/watch?v=7RWbq-lbBlk');
    await tester.pump();

    // Still hidden until Load succeeds.
    expect(find.text('Export GIF'), findsNothing);
    expect(find.text('Preview'), findsNothing);

    await vm.probeSourceDuration();
    await tester.pump();

    expect(find.text('Export GIF'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Loaded'), findsOneWidget);
  });

  testWidgets('GifPreviewCard shows Within 5 MB and Over 5 MB labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GifPreviewCard(
                result: const PipelineCompleted(
                  outputPath: '/nonexistent/ok.gif',
                  sizeBytes: 2 * 1024 * 1024,
                  exceedsSteamLimit: false,
                  steamPatchApplied: true,
                ),
                onOpenFolder: () {},
              ),
              GifPreviewCard(
                result: const PipelineCompleted(
                  outputPath: '/nonexistent/big.gif',
                  sizeBytes: 6 * 1024 * 1024,
                  exceedsSteamLimit: true,
                  steamPatchApplied: true,
                ),
                onOpenFolder: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Within 5 MB'), findsOneWidget);
    expect(find.textContaining('Over 5 MB'), findsOneWidget);
  });
}
