import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/tool_status.dart';
import '../services/managed_binary_installer_service.dart';
import '../services/process_runner_service.dart';
import '../services/tool_locator_service.dart';
import '../services/ytdlp_service.dart';

/// Single source of truth for external binary locations, overrides, and managed installs.
final class ToolRepository {
  ToolRepository({
    required this._locator,
    required this._processRunner,
    required this._ytDlpService,
    ManagedBinaryInstallerService? installer,
    Future<String> Function()? managedBinDirProvider,
  }) : _installer = installer ?? ManagedBinaryInstallerService(),
       _managedBinDirProvider = managedBinDirProvider ?? _defaultManagedBinDir;

  final ToolLocatorService _locator;
  final ProcessRunner _processRunner;
  final YtDlpService _ytDlpService;
  final ManagedBinaryInstallerService _installer;
  final Future<String> Function() _managedBinDirProvider;

  final Map<ExternalTool, String> _manualOverrides = {};
  final Map<ExternalTool, ToolStatus> _statuses = {};

  Future<void> applyStoredOverrides(Map<ExternalTool, String> overrides) async {
    _manualOverrides
      ..clear()
      ..addAll(overrides);
    await refreshAll();
  }

  Map<ExternalTool, String> get manualOverrides =>
      Map.unmodifiable(_manualOverrides);

  ToolStatus? statusFor(ExternalTool tool) => _statuses[tool];

  String? overrideFor(ExternalTool tool) => _manualOverrides[tool];

  String installHint(ExternalTool tool) => _locator.installHint(tool);

  Future<Map<ExternalTool, ToolStatus>> refreshAll() async {
    final managedDir = await _safeManagedBinDir();
    for (final tool in ExternalTool.values) {
      _statuses[tool] = await _locator.locate(
        tool,
        manualOverride: _manualOverrides[tool],
        managedBinDir: managedDir,
      );
    }
    return Map.unmodifiable(_statuses);
  }

  Future<ToolStatus> setOverride(ExternalTool tool, String? path) async {
    if (path == null || path.trim().isEmpty) {
      _manualOverrides.remove(tool);
    } else {
      _manualOverrides[tool] = path.trim();
    }
    final managedDir = await _safeManagedBinDir();
    final status = await _locator.locate(
      tool,
      manualOverride: _manualOverrides[tool],
      managedBinDir: managedDir,
    );
    _statuses[tool] = status;
    return status;
  }

  Future<ProcessResultData> updateYtDlp() async {
    final managedDir = await _safeManagedBinDir();
    final status =
        _statuses[ExternalTool.ytDlp] ??
        await _locator.locate(
          ExternalTool.ytDlp,
          manualOverride: _manualOverrides[ExternalTool.ytDlp],
          managedBinDir: managedDir,
        );
    final exe = status.executablePath;
    if (exe == null) {
      return const ProcessResultData(
        exitCode: 1,
        stdout: '',
        stderr: 'yt-dlp is not available.',
      );
    }
    try {
      final res = await _processRunner.run(
        exe,
        _ytDlpService.buildUpdateArgs(),
      );
      await refreshAll();
      return res;
    } catch (e) {
      return ProcessResultData(
        exitCode: 1,
        stdout: '',
        stderr: 'Failed to run yt-dlp update: $e',
      );
    }
  }

  /// Opt-in download of official `yt-dlp` release with SHA-256 verification.
  Future<ManagedInstallResult> installManagedYtDlp() async {
    try {
      final managedDir = await _managedBinDirProvider();
      final result = await _installer.installYtDlp(managedDir);
      if (result is ManagedInstallSuccess) {
        await refreshAll();
      }
      return result;
    } catch (e) {
      return ManagedInstallFailure('Could not access managed directory: $e');
    }
  }

  Future<String?> _safeManagedBinDir() async {
    try {
      return await _managedBinDirProvider();
    } catch (_) {
      return null;
    }
  }

  static Future<String> _defaultManagedBinDir() async {
    final support = await getApplicationSupportDirectory();
    return p.join(support.path, 'bin');
  }
}
