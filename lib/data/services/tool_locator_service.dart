import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/models/tool_status.dart';
import 'process_runner_service.dart';

/// Resolves external binaries across Windows, macOS, and Linux without shell calls.
final class ToolLocatorService {
  ToolLocatorService({
    required this._processRunner,
    bool? isWindowsOverride,
    bool? isMacOSOverride,
    Map<String, String>? environmentOverride,
    Future<bool> Function(String path)? fileExistsOverride,
    DateTime Function()? clockOverride,
  }) : _isWindows = isWindowsOverride ?? Platform.isWindows,
       _isMacOS = isMacOSOverride ?? Platform.isMacOS,
       _environment = environmentOverride ?? Platform.environment,
       _fileExists = fileExistsOverride ?? ((path) => File(path).exists()),
       _clock = clockOverride ?? DateTime.now;

  final ProcessRunner _processRunner;
  final bool _isWindows;
  final bool _isMacOS;
  final Map<String, String> _environment;
  final Future<bool> Function(String path) _fileExists;
  final DateTime Function() _clock;

  Future<ToolStatus> locate(
    ExternalTool tool, {
    String? manualOverride,
    String? managedBinDir,
    bool fetchVersion = true,
  }) async {
    final exeName = _isWindows ? '${tool.binaryName}.exe' : tool.binaryName;

    // 1. User manual override
    if (manualOverride != null && manualOverride.trim().isNotEmpty) {
      final candidate = manualOverride.trim();
      if (await _fileExists(candidate)) {
        return _buildStatus(
          tool,
          ToolResolutionSource.override,
          candidate,
          fetchVersion,
        );
      }
    }

    // 2. System PATH via where / which
    final pathMatch = await _locateInPath(exeName);
    if (pathMatch != null) {
      return _buildStatus(
        tool,
        ToolResolutionSource.path,
        pathMatch,
        fetchVersion,
      );
    }

    // 3. Common OS-specific fallback locations
    for (final dir in fallbackDirectories()) {
      final candidate = p.join(dir, exeName);
      if (await _fileExists(candidate)) {
        return _buildStatus(
          tool,
          ToolResolutionSource.osFallback,
          candidate,
          fetchVersion,
        );
      }
    }

    // 4. App-managed verified binary directory
    if (managedBinDir != null && managedBinDir.trim().isNotEmpty) {
      final candidate = p.join(managedBinDir.trim(), exeName);
      if (await _fileExists(candidate)) {
        return _buildStatus(
          tool,
          ToolResolutionSource.managed,
          candidate,
          fetchVersion,
        );
      }
    }

    return ToolStatus(tool: tool, source: ToolResolutionSource.missing);
  }

  /// Returns true when a `yt-dlp` YYYY.MM.DD version string is older than 90 days.
  bool isYtDlpVersionOutdated(String? version) {
    if (version == null) return false;
    final match = RegExp(
      r'^(\d{4})\.(\d{2})\.(\d{2})',
    ).firstMatch(version.trim());
    if (match == null) return false;
    final year = int.tryParse(match.group(1) ?? '');
    final month = int.tryParse(match.group(2) ?? '');
    final day = int.tryParse(match.group(3) ?? '');
    if (year == null || month == null || day == null) return false;
    final releaseDate = DateTime.utc(year, month, day);
    return _clock().toUtc().difference(releaseDate).inDays > 90;
  }

  List<String> fallbackDirectories() {
    if (_isWindows) {
      final localAppData = _environment['LOCALAPPDATA'];
      return [
        if (localAppData != null && localAppData.isNotEmpty)
          p.join(localAppData, 'Microsoft', 'WinGet', 'Links'),
      ];
    }
    if (_isMacOS) {
      return const ['/opt/homebrew/bin', '/usr/local/bin'];
    }
    final home = _environment['HOME'];
    return [
      if (home != null && home.isNotEmpty) p.join(home, '.local', 'bin'),
      '/usr/local/bin',
      '/usr/bin',
    ];
  }

  String installHint(ExternalTool tool) {
    if (_isWindows) {
      return tool == ExternalTool.ytDlp
          ? 'winget install yt-dlp.yt-dlp'
          : 'winget install Gyan.FFmpeg';
    }
    if (_isMacOS) {
      return 'brew install ${tool.binaryName}';
    }
    return tool == ExternalTool.ytDlp
        ? 'pipx install yt-dlp'
        : 'sudo apt install ffmpeg';
  }

  Future<ToolStatus> _buildStatus(
    ExternalTool tool,
    ToolResolutionSource source,
    String path,
    bool fetchVersion,
  ) async {
    final version = fetchVersion ? await _readVersion(tool, path) : null;
    final outdated =
        tool == ExternalTool.ytDlp && isYtDlpVersionOutdated(version);
    return ToolStatus(
      tool: tool,
      source: source,
      executablePath: path,
      version: version,
      isOutdated: outdated,
    );
  }

  Future<String?> _locateInPath(String exeName) async {
    final locator = _isWindows ? 'where' : 'which';
    try {
      final res = await _processRunner.run(locator, [exeName]);
      if (res.exitCode != 0) return null;
      final firstLine = res.stdout
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .firstWhere((line) => line.isNotEmpty, orElse: () => '');
      return firstLine.isEmpty ? null : firstLine;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _readVersion(ExternalTool tool, String executable) async {
    final args = tool == ExternalTool.ytDlp ? ['--version'] : ['-version'];
    try {
      final res = await _processRunner.run(executable, args);
      if (res.exitCode != 0) return null;
      final firstLine = res.stdout
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .firstWhere((line) => line.isNotEmpty, orElse: () => '');
      return firstLine.isEmpty ? null : firstLine;
    } catch (_) {
      return null;
    }
  }
}
