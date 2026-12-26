import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/services/ytdlp_service.dart';
import 'package:gifikindyr/domain/models/clip_request.dart';

void main() {
  const service = YtDlpService();

  group('YtDlpService', () {
    test('formats timestamps as HH:MM:SS', () {
      expect(service.formatTimestamp(Duration.zero), '00:00:00');
      expect(
        service.formatTimestamp(const Duration(minutes: 1, seconds: 56)),
        '00:01:56',
      );
      expect(
        service.formatTimestamp(
          const Duration(hours: 1, minutes: 2, seconds: 3),
        ),
        '01:02:03',
      );
    });

    test('builds safe args preserving complex YouTube URLs', () {
      const url = 'https://www.youtube.com/watch?v=7RWbq-lbBlk&list=PL123&t=5s';
      final args = service.buildDownloadArgs(
        source: const YoutubeClipSource(url),
        start: const Duration(minutes: 1, seconds: 56),
        end: const Duration(minutes: 2, seconds: 1),
        outputTemplate: r'C:\tmp\clip with spaces.%(ext)s',
        ffmpegLocation: r'C:\WinGet\Links',
      );

      expect(
        args,
        containsAllInOrder(['--download-sections', '*00:01:56-00:02:01']),
      );
      expect(
        args,
        containsAllInOrder(['--ffmpeg-location', r'C:\WinGet\Links']),
      );
      expect(args.last, url);
      expect(args[args.length - 2], '--');
      expect(
        args,
        contains('bv*[height<=1080][fps<=30]/bv*[height<=1080]/bv*/b'),
      );
      expect(args, isNot(contains('--force-keyframes-at-cuts')));
    });

    test('parses download progress percentages', () {
      expect(
        service.parseProgress('[download]  42.5% of  2.20MiB at  1.1MiB/s'),
        closeTo(0.425, 0.0001),
      );
      expect(service.parseProgress('[download] 100% of 2.20MiB'), 1.0);
      expect(service.parseProgress('[youtube] Extracting URL'), isNull);
    });
  });
}
