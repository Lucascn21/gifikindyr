import '../../domain/models/clip_request.dart';

/// Builds safe argument lists and parses stdout lines for `yt-dlp`.
final class YtDlpService {
  const YtDlpService();

  static final RegExp _downloadProgressRegex = RegExp(
    r'\[download\]\s+(\d+(?:\.\d+)?)%',
  );

  /// Formats a [Duration] as `HH:MM:SS` for `--download-sections`.
  String formatTimestamp(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 863999);
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  List<String> buildDownloadArgs({
    required YoutubeClipSource source,
    required Duration start,
    required Duration end,
    required String outputTemplate,
    String? ffmpegLocation,
    String? browserCookies,
    int maxHeight = 1080,
    int maxFps = 30,
    bool forceKeyframesAtCuts = false,
  }) {
    final trimmedUrl = source.url.trim();
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw ArgumentError.value(
        source.url,
        'source.url',
        'Only http and https URLs are supported.',
      );
    }
    final startTs = formatTimestamp(start);
    final endTs = formatTimestamp(end);
    final cookies = browserCookies?.trim() ?? '';
    return [
      '--newline',
      '--no-playlist',
      if (cookies.isNotEmpty) ...['--cookies-from-browser', cookies],
      if (ffmpegLocation != null && ffmpegLocation.isNotEmpty) ...[
        '--ffmpeg-location',
        ffmpegLocation,
      ],
      '--download-sections',
      '*$startTs-$endTs',
      '-f',
      'bv*[height<=$maxHeight][fps<=$maxFps]/bv*[height<=$maxHeight]/bv*/b',
      if (forceKeyframesAtCuts) '--force-keyframes-at-cuts',
      '-o',
      outputTemplate,
      '--',
      trimmedUrl,
    ];
  }

  List<String> buildUpdateArgs() => const ['-U'];

  /// Extracts download progress in `[0.0, 1.0]`, or `null` if line has none.
  double? parseProgress(String line) {
    final match = _downloadProgressRegex.firstMatch(line);
    if (match == null) return null;
    final pct = double.tryParse(match.group(1) ?? '');
    if (pct == null) return null;
    return (pct / 100.0).clamp(0.0, 1.0);
  }
}
