import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/repositories/tool_repository.dart';
import 'package:gifikindyr/data/services/media_probe_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';

final class _FakeRunner implements ProcessRunner {
  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async =>
      const ProcessResultData(exitCode: 0, stdout: '193.05\n', stderr: '');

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
  test('MediaProbeService parses decimal seconds cleanly', () {
    final runner = _FakeRunner();
    final probe = MediaProbeService(
      processRunner: runner,
      toolRepository: ToolRepository(
        locator: ToolLocatorService(processRunner: runner),
        processRunner: runner,
        ytDlpService: const YtDlpService(),
      ),
    );

    expect(
      probe.parseSecondsOutput('193.05\n'),
      const Duration(milliseconds: 193050),
    );
    expect(probe.parseSecondsOutput('NA\n'), isNull);
    expect(probe.parseSecondsOutput('-5'), isNull);

    final yt = probe.parseYoutubeProbeOutput(
      '193.05\tTek It (Official)\thttps://i.ytimg.com/vi/7RWbq-lbBlk/hq.jpg\n',
    );
    expect(yt, isNotNull);
    expect(yt!.duration, const Duration(milliseconds: 193050));
    expect(yt.title, 'Tek It (Official)');
    expect(yt.thumbnailUrl, 'https://i.ytimg.com/vi/7RWbq-lbBlk/hq.jpg');
  });
}
