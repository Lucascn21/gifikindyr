import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/services/ffmpeg_service.dart';

void main() {
  const service = FfmpegService();

  group('FfmpegService', () {
    test('builds optimized sRGB diff-palette filter for requested preset', () {
      final filter = service.buildGifFilter(width: 506, fps: 18);
      expect(filter, contains('fps=18'));
      expect(filter, contains('scale=506:-1:flags=lanczos'));
      expect(filter, contains('format=rgb24'));
      expect(filter, contains('palettegen=stats_mode=diff:max_colors=256'));
      expect(filter, contains('diff_mode=rectangle'));
    });

    test(
      'builds args stripping audio and optionally trimming local videos',
      () {
        final args = service.buildGifArgs(
          inputPath: '/tmp/input.mp4',
          outputPath: '/tmp/out.gif',
          width: 630,
          fps: 20,
          start: const Duration(seconds: 5),
          end: const Duration(seconds: 10),
        );

        expect(args, containsAllInOrder(['-ss', '5.000']));
        expect(args, containsAllInOrder(['-to', '10.000']));
        expect(args, contains('-an'));
        expect(args, containsAllInOrder(['-loop', '0', '/tmp/out.gif']));
      },
    );

    test('builds fast single-pass draft args without palettegen', () {
      final args = service.buildDraftGifArgs(
        inputPath: '/tmp/in.mp4',
        outputPath: '/tmp/draft.gif',
        width: 320,
        fps: 8,
      );
      final vf = args[args.indexOf('-vf') + 1];
      expect(vf, contains('fast_bilinear'));
      expect(vf, isNot(contains('palettegen')));
    });

    test('parses encoding progress against total duration', () {
      final progress = service.parseProgress(
        'frame=45 fps=12 size=512KiB time=00:00:02.50 bitrate=1677kbits/s',
        const Duration(seconds: 5),
      );
      expect(progress, closeTo(0.5, 0.001));
      expect(
        service.parseProgress('no timestamp here', const Duration(seconds: 5)),
        isNull,
      );
    });
  });
}
