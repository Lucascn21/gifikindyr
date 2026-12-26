enum ExternalTool {
  ytDlp(label: 'yt-dlp', binaryName: 'yt-dlp'),
  ffmpeg(label: 'ffmpeg', binaryName: 'ffmpeg');

  const ExternalTool({required this.label, required this.binaryName});

  final String label;
  final String binaryName;
}

enum ToolResolutionSource { override, path, osFallback, managed, missing }

final class ToolStatus {
  const ToolStatus({
    required this.tool,
    required this.source,
    this.executablePath,
    this.version,
    this.isOutdated = false,
  });

  final ExternalTool tool;
  final ToolResolutionSource source;
  final String? executablePath;
  final String? version;
  final bool isOutdated;

  bool get isFound =>
      source != ToolResolutionSource.missing && executablePath != null;

  String get sourceLabel => switch (source) {
    ToolResolutionSource.override => 'Manual path',
    ToolResolutionSource.path => 'System PATH',
    ToolResolutionSource.osFallback => 'OS package dir',
    ToolResolutionSource.managed => 'App-managed',
    ToolResolutionSource.missing => 'Missing',
  };

  ToolStatus copyWith({
    ToolResolutionSource? source,
    String? executablePath,
    String? version,
    bool? isOutdated,
  }) {
    return ToolStatus(
      tool: tool,
      source: source ?? this.source,
      executablePath: executablePath ?? this.executablePath,
      version: version ?? this.version,
      isOutdated: isOutdated ?? this.isOutdated,
    );
  }
}
