import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/models/clip_request.dart';
import '../../domain/models/tool_status.dart';
import '../repositories/tool_repository.dart';
import 'process_runner_service.dart';

/// Metadata returned by probing a YouTube URL or local video file.
final class MediaProbeResult {
  const MediaProbeResult({
    required this.duration,
    this.title,
    this.thumbnailUrl,
    this.localFramePath,
  });

  final Duration duration;
  final String? title;
  final String? thumbnailUrl;
  final String? localFramePath;
}

/// Probes source media duration, title, and lightweight preview frame without
/// downloading full videos or adding heavy native player dependencies.
class MediaProbeService {
  const MediaProbeService({
    required this._processRunner,
    required this._toolRepository,
  });

  final ProcessRunner _processRunner;
  final ToolRepository _toolRepository;

  /// Parses seconds string (e.g. `"193.05"`) into a [Duration], or `null` if invalid.
  Duration? parseSecondsOutput(String raw) {
    final firstLine = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    final secs = double.tryParse(firstLine);
    if (secs == null || secs <= 0) return null;
    return Duration(milliseconds: (secs * 1000).round());
  }

  /// Parses `duration\ttitle\tthumbnail` output from `yt-dlp --print`.
  MediaProbeResult? parseYoutubeProbeOutput(String raw) {
    final line = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    if (line.isEmpty) return null;
    final parts = line.split('\t');
    final duration = parseSecondsOutput(parts[0]);
    if (duration == null) return null;

    final title = parts.length > 1 && parts[1].trim().isNotEmpty
        ? parts[1].trim()
        : null;
    final thumb = parts.length > 2 && parts[2].trim().startsWith('http')
        ? parts[2].trim()
        : null;

    return MediaProbeResult(
      duration: duration,
      title: title == 'NA' ? null : title,
      thumbnailUrl: thumb,
    );
  }

  Future<MediaProbeResult?> probe(
    ClipSource source, {
    String? browserCookies,
    String? tempDir,
    Duration previewAt = Duration.zero,
  }) async {
    final statuses = await _toolRepository.refreshAll();
    switch (source) {
      case LocalVideoClipSource(:final filePath):
        final ffPath = statuses[ExternalTool.ffmpeg]?.executablePath;
        if (ffPath == null) return null;
        final isWin = ffPath.toLowerCase().endsWith('.exe');
        final ffprobe = p.join(
          p.dirname(ffPath),
          isWin ? 'ffprobe.exe' : 'ffprobe',
        );
        if (!await File(ffprobe).exists()) return null;
        final ProcessResultData res;
        try {
          res = await _processRunner.run(ffprobe, [
            '-v',
            'error',
            '-show_entries',
            'format=duration',
            '-of',
            'default=noprint_wrappers=1:nokey=1',
            '-i',
            filePath,
          ]);
        } catch (_) {
          return null;
        }
        if (res.exitCode != 0) return null;
        final duration = parseSecondsOutput(res.stdout);
        if (duration == null) return null;

        String? framePath;
        if (tempDir != null && tempDir.isNotEmpty) {
          framePath = await _extractLocalFrame(
            ffmpegExe: ffPath,
            inputPath: filePath,
            tempDir: tempDir,
            at: previewAt,
          );
        }

        return MediaProbeResult(
          duration: duration,
          title: p.basename(filePath),
          localFramePath: framePath,
        );

      case YoutubeClipSource(:final url):
        final trimmedUrl = url.trim();
        final uri = Uri.tryParse(trimmedUrl);
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
          return null;
        }
        final ytPath = statuses[ExternalTool.ytDlp]?.executablePath;
        if (ytPath == null) return null;
        final ProcessResultData res;
        try {
          res = await _processRunner.run(ytPath, [
            '--no-playlist',
            if (browserCookies != null && browserCookies.trim().isNotEmpty) ...[
              '--cookies-from-browser',
              browserCookies.trim(),
            ],
            '--print',
            '%(duration)s\t%(title)s\t%(thumbnail)s',
            '--',
            trimmedUrl,
          ]);
        } catch (_) {
          return null;
        }
        if (res.exitCode != 0) return null;
        return parseYoutubeProbeOutput(res.stdout);
    }
  }

  Future<String?> _extractLocalFrame({
    required String ffmpegExe,
    required String inputPath,
    required String tempDir,
    required Duration at,
  }) async {
    try {
      await Directory(tempDir).create(recursive: true);
      final outPath = p.join(
        tempDir,
        'gifikindyr_preview_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      final secs = (at.inMilliseconds / 1000.0).toStringAsFixed(2);
      final res = await _processRunner.run(ffmpegExe, [
        '-y',
        '-ss',
        secs,
        '-i',
        inputPath,
        '-frames:v',
        '1',
        '-vf',
        'scale=640:-1',
        outPath,
      ]);
      if (res.exitCode == 0 && await File(outPath).exists()) {
        return outPath;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
