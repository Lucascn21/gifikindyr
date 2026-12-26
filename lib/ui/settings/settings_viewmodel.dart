import 'package:flutter/foundation.dart';

import '../../data/repositories/tool_repository.dart';
import '../../data/services/managed_binary_installer_service.dart';
import '../../data/services/settings_storage_service.dart';
import '../../domain/models/tool_status.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._toolRepository,
    SettingsStorageService? storageService,
  }) : _storage = storageService;

  final ToolRepository _toolRepository;
  final SettingsStorageService? _storage;

  Map<ExternalTool, ToolStatus> _statuses = const {};
  Map<ExternalTool, ToolStatus> get statuses => _statuses;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  String installHint(ExternalTool tool) => _toolRepository.installHint(tool);

  String? overrideFor(ExternalTool tool) => _toolRepository.overrideFor(tool);

  bool get isFfmpegReady => _statuses[ExternalTool.ffmpeg]?.isFound ?? false;
  bool get isYtDlpReady => _statuses[ExternalTool.ytDlp]?.isFound ?? false;
  bool get isYtDlpOutdated =>
      _statuses[ExternalTool.ytDlp]?.isOutdated ?? false;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _statusMessage = null;
    _safeNotify();
    try {
      final storage = _storage;
      if (storage != null) {
        final prefs = await storage.load();
        await _toolRepository.applyStoredOverrides(prefs.toolOverrides);
        _statuses = Map.unmodifiable({
          for (final tool in ExternalTool.values)
            tool: ?_toolRepository.statusFor(tool),
        });
      } else {
        _statuses = await _toolRepository.refreshAll();
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> setManualOverride(ExternalTool tool, String? path) async {
    _isLoading = true;
    _safeNotify();
    try {
      final updated = await _toolRepository.setOverride(tool, path);
      _statuses = {..._statuses, tool: updated};
      final storage = _storage;
      if (storage != null) {
        final prefs = await storage.load();
        await storage.save(
          prefs.copyWith(toolOverrides: _toolRepository.manualOverrides),
        );
      }
      _statusMessage = updated.isFound
          ? '${tool.label} path saved.'
          : 'No valid executable found at that path.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> updateYtDlp() async {
    _isLoading = true;
    _statusMessage = 'Updating yt-dlp...';
    _safeNotify();
    try {
      final res = await _toolRepository.updateYtDlp();
      _statuses = await _toolRepository.refreshAll();
      _statusMessage = res.exitCode == 0
          ? 'yt-dlp is up to date.'
          : 'Update failed (exit code ${res.exitCode}).';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> downloadManagedYtDlp() async {
    _isLoading = true;
    _statusMessage = 'Downloading yt-dlp and verifying SHA-256...';
    _safeNotify();
    try {
      final result = await _toolRepository.installManagedYtDlp();
      switch (result) {
        case ManagedInstallSuccess(:final sha256Hex):
          _statuses = await _toolRepository.refreshAll();
          final shortHash = sha256Hex.substring(0, 12);
          _statusMessage =
              'Verified and installed app-managed yt-dlp (SHA-256 $shortHash...).';
        case ManagedInstallFailure(:final message):
          _statusMessage = message;
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }
}
