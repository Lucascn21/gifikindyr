import 'steam_preset.dart';

/// Input source for GIF creation.
sealed class ClipSource {
  const ClipSource();
}

final class YoutubeClipSource extends ClipSource {
  const YoutubeClipSource(this.url);
  final String url;
}

final class LocalVideoClipSource extends ClipSource {
  const LocalVideoClipSource(this.filePath);
  final String filePath;
}

/// Immutable request describing a single clip-to-GIF job.
final class ClipRequest {
  const ClipRequest({
    required this.source,
    required this.start,
    required this.end,
    required this.fps,
    required this.preset,
    required this.outputDir,
    required this.outputName,
    this.customWidth,
    this.sizeTarget = SizeTarget.steam5Mb,
    this.applySteamPatch = true,
    this.browserCookies = '',
    this.autoFitToTarget = false,
  });

  final ClipSource source;
  final Duration start;
  final Duration end;
  final int fps;
  final SteamPreset preset;
  final String outputDir;
  final String outputName;
  final int? customWidth;
  final SizeTarget sizeTarget;
  final bool applySteamPatch;
  final String browserCookies;
  final bool autoFitToTarget;

  int get effectiveWidth => preset == SteamPreset.custom
      ? (customWidth ?? preset.width)
      : preset.width;

  Duration get duration => end - start;

  bool get shouldPatchTrailingByte =>
      applySteamPatch && preset.supportsSteamPatch;
}
