import '../models/steam_preset.dart';

/// Exhaustive events emitted by the GIF creation pipeline.
sealed class PipelineEvent {
  const PipelineEvent();
}

final class PipelineIdle extends PipelineEvent {
  const PipelineIdle();
}

final class PipelineDownloading extends PipelineEvent {
  const PipelineDownloading({this.progress, this.message = ''});

  final double? progress;
  final String message;
}

final class PipelineEncoding extends PipelineEvent {
  const PipelineEncoding({this.progress, this.message = ''});

  final double? progress;
  final String message;
}

final class PipelinePatching extends PipelineEvent {
  const PipelinePatching();
}

final class PipelineDraftReady extends PipelineEvent {
  const PipelineDraftReady({
    required this.draftPath,
    required this.width,
    required this.fps,
    this.start = Duration.zero,
    this.end = Duration.zero,
  });

  final String draftPath;
  final int width;
  final int fps;
  final Duration start;
  final Duration end;
}

final class PipelineCompleted extends PipelineEvent {
  const PipelineCompleted({
    required this.outputPath,
    required this.sizeBytes,
    required this.exceedsSteamLimit,
    required this.steamPatchApplied,
    this.sizeTarget = SizeTarget.steam5Mb,
    this.start,
    this.end,
  });

  final String outputPath;
  final int sizeBytes;
  final bool exceedsSteamLimit;
  final bool steamPatchApplied;
  final SizeTarget sizeTarget;
  final Duration? start;
  final Duration? end;

  bool get exceedsTarget {
    final max = sizeTarget.maxBytes;
    if (max == null) return false;
    return sizeBytes > max;
  }
}

final class PipelineCancelled extends PipelineEvent {
  const PipelineCancelled();
}

final class PipelineFailed extends PipelineEvent {
  const PipelineFailed(this.message, {this.detail});

  final String message;
  final String? detail;
}
