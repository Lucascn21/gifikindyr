/// Builds safe argument lists and parses progress for `ffmpeg`.
final class FfmpegService {
  const FfmpegService();

  static final RegExp _timeRegex = RegExp(
    r'time=(\d{2}):(\d{2}):(\d{2}(?:\.\d+)?)',
  );

  /// Generates an optimized Lanczos + sRGB + diff-palette filtergraph for Steam GIFs.
  String buildGifFilter({required int width, required int fps}) {
    return 'fps=$fps,'
        'scale=$width:-1:flags=lanczos,'
        'format=rgb24,'
        'split[s0][s1];'
        '[s0]palettegen=stats_mode=diff:max_colors=256[p];'
        '[s1][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle';
  }

  List<String> buildGifArgs({
    required String inputPath,
    required String outputPath,
    required int width,
    required int fps,
    Duration? start,
    Duration? end,
  }) {
    return [
      '-y',
      if (start != null) ...['-ss', _formatSeconds(start)],
      if (end != null) ...['-to', _formatSeconds(end)],
      '-i',
      inputPath,
      '-an',
      '-vf',
      buildGifFilter(width: width, fps: fps),
      '-loop',
      '0',
      outputPath,
    ];
  }

  /// Fast single-pass GIF args for quick draft previews (no palettegen pass).
  List<String> buildDraftGifArgs({
    required String inputPath,
    required String outputPath,
    required int width,
    required int fps,
    Duration? start,
    Duration? end,
  }) {
    return [
      '-y',
      if (start != null) ...['-ss', _formatSeconds(start)],
      if (end != null) ...['-to', _formatSeconds(end)],
      '-i',
      inputPath,
      '-an',
      '-vf',
      'fps=$fps,scale=$width:-1:flags=fast_bilinear',
      '-loop',
      '0',
      outputPath,
    ];
  }

  /// Extracts encoding progress in `[0.0, 1.0]` given expected [totalDuration].
  double? parseProgress(String line, Duration totalDuration) {
    if (totalDuration <= Duration.zero) return null;
    final match = _timeRegex.firstMatch(line);
    if (match == null) return null;

    final hours = int.tryParse(match.group(1) ?? '') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '') ?? 0;
    final seconds = double.tryParse(match.group(3) ?? '') ?? 0;
    final elapsedMs = ((hours * 3600 + minutes * 60 + seconds) * 1000).round();
    return (elapsedMs / totalDuration.inMilliseconds).clamp(0.0, 1.0);
  }

  String _formatSeconds(Duration d) {
    final secs = d.inMilliseconds / 1000.0;
    return secs.toStringAsFixed(3);
  }
}
