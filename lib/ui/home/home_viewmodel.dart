import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/repositories/gif_job_repository.dart';
import '../../data/services/media_probe_service.dart';
import '../../data/services/settings_storage_service.dart';
import '../../domain/events/pipeline_event.dart';
import '../../domain/models/clip_request.dart';
import '../../domain/models/steam_preset.dart';

enum InputMode { youtube, localFile }

enum StagePreviewMode { raw, steamShowcase }

final class _ModeSnapshot {
  _ModeSnapshot({
    this.startText = '00:00',
    this.endText = '00:05',
    this.sourceDuration,
    this.lastLoadedSourceKey,
    this.sourceTitle,
    this.sourceThumbnailUrl,
    this.localPreviewFramePath,
    this.pipelineState = const PipelineIdle(),
  });

  String startText;
  String endText;
  Duration? sourceDuration;
  String? lastLoadedSourceKey;
  String? sourceTitle;
  String? sourceThumbnailUrl;
  String? localPreviewFramePath;
  PipelineEvent pipelineState;
}

/// Formats a [Duration] as `MM:SS` or `HH:MM:SS`.
String formatClipTimestamp(Duration duration) {
  final total = duration.inSeconds.clamp(0, 863999);
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) {
    return '${h.toString().padLeft(2, '0')}:$mm:$ss';
  }
  return '$mm:$ss';
}

/// Parses `SS`, `MM:SS`, or `HH:MM:SS` into a [Duration].
Duration? parseClipTimestamp(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final parts = trimmed.split(':');
  if (parts.length > 3) return null;

  final nums = <int>[];
  for (final part in parts) {
    final value = int.tryParse(part);
    if (value == null || value < 0) return null;
    nums.add(value);
  }

  if (nums.length == 1) {
    return Duration(seconds: nums[0]);
  }
  if (nums.length == 2) {
    if (nums[1] >= 60) return null;
    return Duration(minutes: nums[0], seconds: nums[1]);
  }
  if (nums[1] >= 60 || nums[2] >= 60) return null;
  return Duration(hours: nums[0], minutes: nums[1], seconds: nums[2]);
}

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this._gifJobRepository,
    SettingsStorageService? storageService,
    MediaProbeService? probeService,
    Future<String> Function()? tempDirProvider,
  }) : _storage = storageService,
       _probe = probeService,
       _tempDirProvider =
           tempDirProvider ??
           (() async => (await getTemporaryDirectory()).path);

  final GifJobRepository _gifJobRepository;
  final SettingsStorageService? _storage;
  final MediaProbeService? _probe;
  final Future<String> Function() _tempDirProvider;

  final ValueNotifier<PipelineEvent> pipelineState =
      ValueNotifier<PipelineEvent>(const PipelineIdle());
  final ValueNotifier<List<String>> logs = ValueNotifier<List<String>>(
    const [],
  );

  static const String steamConsoleSnippet =
      r"$J('#image_width').val(1000);$J('#image_height').val(1);";
  static const String steamUploadUrl =
      'https://steamcommunity.com/sharedfiles/edititem/767/3/';
  static const List<String> browserCookieOptions = [
    '',
    'chrome',
    'edge',
    'firefox',
    'brave',
  ];

  final Map<InputMode, _ModeSnapshot> _modeSnapshots = {
    InputMode.youtube: _ModeSnapshot(),
    InputMode.localFile: _ModeSnapshot(),
  };

  InputMode _inputMode = InputMode.youtube;
  InputMode get inputMode => _inputMode;

  StagePreviewMode _previewMode = StagePreviewMode.steamShowcase;
  StagePreviewMode get previewMode => _previewMode;

  String _url = '';
  String get url => _url;

  String _localFilePath = '';
  String get localFilePath => _localFilePath;

  String _startText = '00:00';
  String get startText => _startText;

  String _endText = '00:05';
  String get endText => _endText;

  Duration? _sourceDuration;
  Duration? get sourceDuration => _sourceDuration;

  String? _lastLoadedSourceKey;

  String? _sourceTitle;
  String? get sourceTitle => _sourceTitle;

  String? _sourceThumbnailUrl;
  String? get sourceThumbnailUrl => _sourceThumbnailUrl;

  String? _localPreviewFramePath;
  String? get localPreviewFramePath => _localPreviewFramePath;

  bool _isProbing = false;
  bool get isProbing => _isProbing;

  bool _isDraftJob = false;
  bool get isDraftJob => _isDraftJob;

  bool get isPreviewing => isBusy && _isDraftJob;
  bool get isExporting => isBusy && !_isDraftJob;

  String _outputName = 'gifikindyr_output';
  String get outputName => _outputName;

  String _outputDir = '';
  String get outputDir => _outputDir;

  SteamPreset _preset = SteamPreset.artworkMain;
  SteamPreset get preset => _preset;

  SizeTarget _sizeTarget = SizeTarget.steam5Mb;
  SizeTarget get sizeTarget => _sizeTarget;

  int _customWidth = 506;
  int get customWidth => _customWidth;

  int _fps = 18;
  int get fps => _fps;

  bool _applySteamPatch = true;
  bool get applySteamPatch => _applySteamPatch;

  String _browserCookies = '';
  String get browserCookies => _browserCookies;

  String? _validationError;
  String? get validationError => _validationError;

  StreamSubscription<PipelineEvent>? _subscription;

  int get effectiveWidth =>
      _preset == SteamPreset.custom ? _customWidth : _preset.width;

  Duration? get clipDuration {
    final s = parseClipTimestamp(_startText);
    final e = parseClipTimestamp(_endText);
    if (s == null || e == null || e <= s) return null;
    return e - s;
  }

  int? get estimatedFrames {
    final dur = clipDuration;
    if (dur == null) return null;
    return (dur.inMilliseconds / 1000.0 * _fps).round();
  }

  bool get hasSourceInput {
    if (_inputMode == InputMode.youtube) {
      final trimmed = _url.trim();
      final uri = Uri.tryParse(trimmed);
      return trimmed.isNotEmpty && uri != null && uri.hasScheme;
    }
    return _localFilePath.trim().isNotEmpty;
  }

  String get _currentSourceKey => _inputMode == InputMode.youtube
      ? 'yt:${_url.trim()}'
      : 'local:${_localFilePath.trim()}';

  /// True when the active source has been successfully loaded and probed.
  bool get isSourceLoaded =>
      hasSourceInput &&
      _sourceDuration != null &&
      _lastLoadedSourceKey == _currentSourceKey;

  /// True when the active source has not been loaded yet (or changed since last load).
  bool get canLoad =>
      hasSourceInput && !isBusy && !_isProbing && !isSourceLoaded;

  static const Duration maxDraftPreviewDuration = Duration(seconds: 15);

  /// Returns the effective end timestamp rendered for a fast draft preview.
  Duration effectiveDraftEnd(Duration start, Duration end) {
    final maxEnd = start + maxDraftPreviewDuration;
    return end > maxEnd ? maxEnd : end;
  }

  /// True when start/end parse cleanly, `end > start`, and `end <= sourceDuration`.
  bool get isTrimValid {
    final s = parseClipTimestamp(_startText);
    final e = parseClipTimestamp(_endText);
    if (s == null || e == null || e <= s) return false;
    final dur = _sourceDuration;
    if (dur != null && e > dur) return false;
    return true;
  }

  /// True when the active source is loaded, trim is valid, and no preview matches it.
  bool get canPreview {
    if (!isSourceLoaded || !isTrimValid || isBusy) return false;
    if (pipelineState.value is! PipelineDraftReady) return true;
    return isDraftOutdated;
  }

  /// Target file path that will be written on export.
  String get targetOutputPath {
    final trimmed = _outputName.trim();
    final base = trimmed.isEmpty ? 'gifikindyr_output' : trimmed;
    final clean = base
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\.gif$', caseSensitive: false), '');
    final name = clean.isEmpty ? 'gifikindyr_output' : clean;
    final dir = _outputDir.trim();
    return dir.isEmpty ? '$name.gif' : '$dir${_sep(dir)}$name.gif';
  }

  String _sep(String path) => path.contains('\\') ? '\\' : '/';

  bool get isBusy {
    final s = pipelineState.value;
    return s is PipelineDownloading ||
        s is PipelineEncoding ||
        s is PipelinePatching;
  }

  /// True when a rendered draft preview no longer matches the active trim range.
  bool get isDraftOutdated {
    final s = pipelineState.value;
    if (s is! PipelineDraftReady) return false;
    final currentStart = parseClipTimestamp(_startText);
    final currentEnd = parseClipTimestamp(_endText);
    if (currentStart == null ||
        currentEnd == null ||
        currentEnd <= currentStart) {
      return false;
    }
    return currentStart != s.start || currentEnd != s.end;
  }

  /// True when the last exported GIF no longer matches the active trim range.
  bool get isExportOutdated {
    final s = pipelineState.value;
    if (s is! PipelineCompleted || s.start == null || s.end == null) {
      return false;
    }
    final currentStart = parseClipTimestamp(_startText);
    final currentEnd = parseClipTimestamp(_endText);
    if (currentStart == null ||
        currentEnd == null ||
        currentEnd <= currentStart) {
      return false;
    }
    return currentStart != s.start || currentEnd != s.end;
  }

  Future<void> loadPreferences() async {
    final storage = _storage;
    if (storage == null) return;
    final prefs = await storage.load();
    if (prefs.outputDir != null && prefs.outputDir!.isNotEmpty) {
      _outputDir = prefs.outputDir!;
    }
    _preset = prefs.preset;
    _sizeTarget = prefs.sizeTarget;
    _fps = prefs.fps;
    _customWidth = prefs.customWidth;
    _applySteamPatch = prefs.applySteamPatch;
    _browserCookies = prefs.browserCookies;
    _previewMode = _preset.isSteam
        ? StagePreviewMode.steamShowcase
        : StagePreviewMode.raw;
    notifyListeners();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) return;
    final current = await storage.load();
    await storage.save(
      current.copyWith(
        outputDir: _outputDir.isEmpty ? null : _outputDir,
        preset: _preset,
        sizeTarget: _sizeTarget,
        fps: _fps,
        customWidth: _customWidth,
        applySteamPatch: _applySteamPatch,
        browserCookies: _browserCookies,
      ),
    );
  }

  void setInputMode(InputMode mode) {
    if (_inputMode == mode) return;
    // Save current tab state so switching YouTube <-> Local never loses loaded info, trim, or preview.
    _modeSnapshots[_inputMode] = _ModeSnapshot(
      startText: _startText,
      endText: _endText,
      sourceDuration: _sourceDuration,
      lastLoadedSourceKey: _lastLoadedSourceKey,
      sourceTitle: _sourceTitle,
      sourceThumbnailUrl: _sourceThumbnailUrl,
      localPreviewFramePath: _localPreviewFramePath,
      pipelineState: pipelineState.value,
    );
    _inputMode = mode;
    final restored = _modeSnapshots[mode]!;
    _startText = restored.startText;
    _endText = restored.endText;
    _sourceDuration = restored.sourceDuration;
    _lastLoadedSourceKey = restored.lastLoadedSourceKey;
    _sourceTitle = restored.sourceTitle;
    _sourceThumbnailUrl = restored.sourceThumbnailUrl;
    _localPreviewFramePath = restored.localPreviewFramePath;
    pipelineState.value = restored.pipelineState;
    _validationError = null;
    _safeNotify();
  }

  void _clearProbeState() {
    _sourceDuration = null;
    _lastLoadedSourceKey = null;
    _sourceTitle = null;
    _sourceThumbnailUrl = null;
    _localPreviewFramePath = null;
  }

  void setPreviewMode(StagePreviewMode mode) {
    if (_previewMode == mode) return;
    _previewMode = mode;
    notifyListeners();
  }

  void setUrl(String value) {
    if (_url == value) return;
    if (_sourceDuration != null) {
      _clearProbeState();
      pipelineState.value = const PipelineIdle();
    }
    _url = value;
    _validationError = null;
    _safeNotify();
  }

  void setLocalFilePath(String value) {
    _localFilePath = value;
    _clearProbeState();
    _validationError = null;
    notifyListeners();
    if (value.trim().isNotEmpty) {
      unawaited(probeSourceDuration());
    }
  }

  void setStartText(String value) {
    _startText = value;
    notifyListeners();
  }

  void setEndText(String value) {
    _endText = value;
    notifyListeners();
  }

  void setTrimRangeSeconds(double startSec, double endSec) {
    final maxSec = _sourceDuration?.inSeconds ?? 863999;
    var sSec = startSec.round().clamp(0, maxSec > 0 ? maxSec - 1 : 0);
    var eSec = endSec.round().clamp(1, maxSec > 0 ? maxSec : 1);
    if (eSec <= sSec) {
      if (sSec + 1 <= maxSec) {
        eSec = sSec + 1;
      } else {
        sSec = (eSec - 1).clamp(0, maxSec);
      }
    }
    if (eSec <= sSec) return;
    _startText = formatClipTimestamp(Duration(seconds: sSec));
    _endText = formatClipTimestamp(Duration(seconds: eSec));
    _safeNotify();
  }

  /// Extracts a fresh static preview frame when scrubbing a local video.
  Future<void> refreshLocalFrameIfApplicable() async {
    if (_inputMode != InputMode.localFile ||
        _localFilePath.trim().isEmpty ||
        isBusy) {
      return;
    }
    await probeSourceDuration();
  }

  Future<void> probeSourceDuration() async {
    final probe = _probe;
    if (probe == null || _isProbing) return;
    final ClipSource? source = _inputMode == InputMode.youtube
        ? (_url.trim().isEmpty ? null : YoutubeClipSource(_url.trim()))
        : (_localFilePath.trim().isEmpty
              ? null
              : LocalVideoClipSource(_localFilePath.trim()));
    if (source == null) return;

    _isProbing = true;
    _validationError = null;
    notifyListeners();
    try {
      String? tempDir;
      try {
        tempDir = await _tempDirProvider();
      } catch (_) {
        tempDir = null;
      }
      final startAt = parseClipTimestamp(_startText) ?? Duration.zero;
      final result = await probe.probe(
        source,
        browserCookies: _browserCookies,
        tempDir: tempDir,
        previewAt: startAt,
      );
      if (result != null && result.duration > Duration.zero) {
        _sourceDuration = result.duration;
        _lastLoadedSourceKey = _currentSourceKey;
        _sourceTitle = result.title;
        _sourceThumbnailUrl = result.thumbnailUrl;
        _localPreviewFramePath = result.localFramePath;
        final currentEnd = parseClipTimestamp(_endText);
        final currentStart = parseClipTimestamp(_startText);
        if (currentStart == null || currentStart >= result.duration) {
          _startText = '00:00';
        }
        if (currentEnd == null || currentEnd > result.duration) {
          final maxEnd = result.duration.inSeconds < 5
              ? result.duration.inSeconds
              : 5;
          _endText = formatClipTimestamp(Duration(seconds: maxEnd));
        }
      } else {
        _validationError =
            'Could not load source. Check the URL or file and try again.';
      }
    } finally {
      _isProbing = false;
      notifyListeners();
    }
  }

  void setOutputName(String value) => _outputName = value;

  void setOutputDir(String value) {
    _outputDir = value;
    _validationError = null;
    notifyListeners();
    unawaited(_persist());
  }

  void setPreset(SteamPreset value) {
    _preset = value;
    _sizeTarget = value.defaultSizeTarget;
    _previewMode = value.isSteam
        ? StagePreviewMode.steamShowcase
        : StagePreviewMode.raw;
    notifyListeners();
    unawaited(_persist());
  }

  void setSizeTarget(SizeTarget value) {
    _sizeTarget = value;
    notifyListeners();
    unawaited(_persist());
  }

  void setCustomWidth(int value) {
    _customWidth = value.clamp(64, 1920);
    notifyListeners();
    unawaited(_persist());
  }

  void setFps(int value) {
    _fps = value.clamp(10, 30);
    notifyListeners();
    unawaited(_persist());
  }

  void setApplySteamPatch(bool value) {
    _applySteamPatch = value;
    notifyListeners();
    unawaited(_persist());
  }

  void setBrowserCookies(String value) {
    _browserCookies = value;
    notifyListeners();
    unawaited(_persist());
  }

  /// Validates current form fields and returns a [ClipRequest] or sets [validationError].
  ClipRequest? buildValidatedRequest({bool autoFit = false}) {
    final ClipSource source;
    if (_inputMode == InputMode.youtube) {
      final trimmed = _url.trim();
      final uri = Uri.tryParse(trimmed);
      if (trimmed.isEmpty || uri == null || !uri.hasScheme) {
        _validationError =
            'Enter a valid video URL (e.g. https://youtube.com/...).';
        notifyListeners();
        return null;
      }
      source = YoutubeClipSource(trimmed);
    } else {
      if (_localFilePath.trim().isEmpty) {
        _validationError = 'Select a local video file (MP4, WebM, MKV, MOV).';
        notifyListeners();
        return null;
      }
      source = LocalVideoClipSource(_localFilePath.trim());
    }

    final start = parseClipTimestamp(_startText);
    final end = parseClipTimestamp(_endText);
    if (start == null || end == null) {
      _validationError = 'Invalid time format. Use MM:SS or HH:MM:SS.';
      notifyListeners();
      return null;
    }
    if (end <= start) {
      _validationError = 'End time must be greater than start time.';
      notifyListeners();
      return null;
    }
    if (_outputDir.trim().isEmpty) {
      _validationError = 'Choose an output folder.';
      notifyListeners();
      return null;
    }

    _validationError = null;
    notifyListeners();

    return ClipRequest(
      source: source,
      start: start,
      end: end,
      fps: _fps,
      preset: _preset,
      customWidth: _customWidth,
      outputDir: _outputDir.trim(),
      outputName: _outputName.trim(),
      sizeTarget: _sizeTarget,
      applySteamPatch: _applySteamPatch,
      browserCookies: _browserCookies,
      autoFitToTarget: autoFit,
    );
  }

  Future<void> start({bool autoFit = false, bool isDraft = false}) async {
    if (isBusy) return;
    final request = buildValidatedRequest(autoFit: autoFit);
    if (request == null) return;

    _isDraftJob = isDraft;
    logs.value = const [];
    pipelineState.value = isDraft
        ? const PipelineEncoding(
            progress: null,
            message: 'Preparing preview...',
          )
        : const PipelineEncoding(
            progress: null,
            message: 'Preparing export...',
          );
    _safeNotify();

    final String tempDir;
    try {
      tempDir = await _tempDirProvider();
    } catch (e) {
      if (!_disposed) {
        pipelineState.value = PipelineFailed(
          'Could not access temporary directory.',
          detail: '$e',
        );
        _safeNotify();
      }
      return;
    }
    if (_disposed) return;

    await _subscription?.cancel();
    _subscription = _gifJobRepository
        .run(
          request,
          tempDir: tempDir,
          isDraft: isDraft,
          onLog: (line) {
            if (_disposed) return;
            final current = logs.value;
            final next = current.length >= 250
                ? [...current.sublist(current.length - 249), line]
                : [...current, line];
            logs.value = next;
          },
        )
        .listen((event) {
          if (_disposed) return;
          final wasBusy = isBusy;
          pipelineState.value = event;
          if (wasBusy != isBusy ||
              event is PipelineCompleted ||
              event is PipelineDraftReady ||
              event is PipelineFailed ||
              event is PipelineCancelled) {
            _safeNotify();
          }
        });
  }

  void cancel() {
    _gifJobRepository.cancel();
    unawaited(_subscription?.cancel());
    pipelineState.value = const PipelineCancelled();
    notifyListeners();
  }

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _gifJobRepository.cancel();
    unawaited(_subscription?.cancel());
    pipelineState.dispose();
    logs.dispose();
    super.dispose();
  }
}
