import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/events/pipeline_event.dart';
import '../../domain/models/clip_request.dart';
import '../../domain/models/steam_preset.dart';
import '../../domain/models/tool_status.dart';
import '../services/ffmpeg_service.dart';
import '../services/gif_patcher_service.dart';
import '../services/process_runner_service.dart';
import '../services/size_fit_planner.dart';
import '../services/ytdlp_service.dart';
import 'tool_repository.dart';

/// Orchestrates clip download -> GIF encoding -> optional auto-fit -> Steam patch.
class GifJobRepository {
  GifJobRepository({
    required this._toolRepository,
    required this._processRunner,
    required this._ytDlpService,
    required this._ffmpegService,
    required this._gifPatcherService,
    this._sizeFitPlanner = const SizeFitPlanner(),
  });

  final ToolRepository _toolRepository;
  final ProcessRunner _processRunner;
  final YtDlpService _ytDlpService;
  final FfmpegService _ffmpegService;
  final GifPatcherService _gifPatcherService;
  final SizeFitPlanner _sizeFitPlanner;

  RunningProcess? _activeProcess;
  bool _cancelRequested = false;
  final Map<String, String> _fullClipCache = {};
  final Map<String, String> _draftClipCache = {};

  void cancel() {
    _cancelRequested = true;
    _activeProcess?.kill();
    _activeProcess = null;
  }

  Stream<PipelineEvent> run(
    ClipRequest request, {
    required String tempDir,
    bool isDraft = false,
    void Function(String line)? onLog,
  }) async* {
    _cancelRequested = false;
    final statuses = await _toolRepository.refreshAll();
    final ffmpegStatus = statuses[ExternalTool.ffmpeg];
    final ffmpegExe = ffmpegStatus?.executablePath;
    if (ffmpegExe == null) {
      yield const PipelineFailed(
        'ffmpeg was not found on this system.',
        detail: 'Open Dependencies to install it or choose a manual path.',
      );
      return;
    }

    String? tempClipPath;
    try {
      String inputForFfmpeg;
      Duration? trimStart;
      Duration? trimEnd;

      switch (request.source) {
        case YoutubeClipSource(:final url):
          final cacheKey =
              '${url.trim()}|${request.start.inSeconds}|${request.end.inSeconds}';
          final fullHit = _fullClipCache[cacheKey];
          final draftHit = isDraft ? _draftClipCache[cacheKey] : null;
          if (fullHit != null && await File(fullHit).exists()) {
            tempClipPath = fullHit;
            inputForFfmpeg = fullHit;
            onLog?.call('Reusing cached full-quality clip.');
          } else if (draftHit != null && await File(draftHit).exists()) {
            tempClipPath = draftHit;
            inputForFfmpeg = draftHit;
            onLog?.call('Reusing cached draft clip.');
          } else {
            final ytStatus = statuses[ExternalTool.ytDlp];
            final ytExe = ytStatus?.executablePath;
            if (ytExe == null) {
              yield const PipelineFailed(
                'yt-dlp was not found on this system.',
                detail:
                    'Open Dependencies to download a verified copy or install it.',
              );
              return;
            }

            final stem = 'clip_${DateTime.now().millisecondsSinceEpoch}';
            final template = p.join(tempDir, '$stem.%(ext)s');
            final targetMaxHeight = isDraft
                ? 480
                : request.effectiveWidth <= 506
                ? 480
                : request.effectiveWidth <= 720
                ? 720
                : 1080;
            final args = _ytDlpService.buildDownloadArgs(
              source: YoutubeClipSource(url),
              start: request.start,
              end: request.end,
              outputTemplate: template,
              ffmpegLocation: p.dirname(ffmpegExe),
              browserCookies: request.browserCookies,
              maxHeight: targetMaxHeight,
              maxFps: 30,
              forceKeyframesAtCuts: false,
            );

            if (_cancelRequested) {
              yield const PipelineCancelled();
              return;
            }
            yield const PipelineDownloading(
              progress: null,
              message: 'Connecting to source...',
            );

            final proc = await _processRunner.start(ytExe, args);
            if (_cancelRequested) {
              proc.kill();
              yield const PipelineCancelled();
              return;
            }
            _activeProcess = proc;
            await for (final line in proc.outputLines) {
              onLog?.call(line);
              final pct =
                  _ytDlpService.parseProgress(line) ??
                  _ffmpegService.parseProgress(line, request.duration);
              if (pct != null) {
                yield PipelineDownloading(progress: pct, message: line);
              }
            }
            final exitCode = await proc.exitCode;
            _activeProcess = null;

            if (_cancelRequested) {
              yield const PipelineCancelled();
              return;
            }
            if (exitCode != 0) {
              yield PipelineFailed(
                'yt-dlp exited with code $exitCode.',
                detail:
                    'Check the log drawer or update yt-dlp in Dependencies.',
              );
              return;
            }

            tempClipPath = await _findDownloadedFile(tempDir, stem);
            if (tempClipPath == null) {
              yield const PipelineFailed('Downloaded clip file was not found.');
              return;
            }
            // Keep separate caches so Export GIF never reuses a 480p draft.
            if (isDraft) {
              _storeCachedClip(_draftClipCache, cacheKey, tempClipPath);
            } else {
              _storeCachedClip(_fullClipCache, cacheKey, tempClipPath);
            }
            inputForFfmpeg = tempClipPath;
          }

        case LocalVideoClipSource(:final filePath):
          inputForFfmpeg = filePath;
          trimStart = request.start;
          trimEnd = request.end;
      }

      if (isDraft) {
        await Directory(tempDir).create(recursive: true);
        final draftPath = p.join(
          tempDir,
          'gifikindyr_draft_${DateTime.now().millisecondsSinceEpoch}.gif',
        );
        const draftWidth = 320;
        const draftFps = 8;
        final draftArgs = _ffmpegService.buildDraftGifArgs(
          inputPath: inputForFfmpeg,
          outputPath: draftPath,
          width: draftWidth,
          fps: draftFps,
          start: trimStart,
          end: trimEnd,
        );
        yield const PipelineEncoding(
          progress: null,
          message: 'Rendering quick draft preview...',
        );
        final proc = await _processRunner.start(ffmpegExe, draftArgs);
        _activeProcess = proc;
        await for (final line in proc.outputLines) {
          onLog?.call(line);
        }
        final exitCode = await proc.exitCode;
        _activeProcess = null;
        if (_cancelRequested) {
          yield const PipelineCancelled();
          return;
        }
        if (exitCode != 0) {
          yield PipelineFailed('Draft preview failed (exit $exitCode).');
          return;
        }
        yield PipelineDraftReady(
          draftPath: draftPath,
          width: draftWidth,
          fps: draftFps,
          start: request.start,
          end: request.end,
        );
        return;
      }

      final safeName = _sanitizeFileName(request.outputName);
      final outputPath = p.join(request.outputDir, '$safeName.gif');
      await Directory(request.outputDir).create(recursive: true);

      final maxBytes = request.sizeTarget.maxBytes;
      final candidates = <({int width, int fps})>[
        (width: request.effectiveWidth, fps: request.fps),
        if (request.autoFitToTarget && maxBytes != null)
          ..._sizeFitPlanner.buildAttempts(
            currentWidth: request.effectiveWidth,
            currentFps: request.fps,
          ),
      ];

      var sizeBytes = 0;
      for (var i = 0; i < candidates.length; i++) {
        final c = candidates[i];
        final isRetry = i > 0;
        final ffmpegArgs = _ffmpegService.buildGifArgs(
          inputPath: inputForFfmpeg,
          outputPath: outputPath,
          width: c.width,
          fps: c.fps,
          start: trimStart,
          end: trimEnd,
        );

        yield PipelineEncoding(
          progress: null,
          message: isRetry
              ? 'Auto-fitting (${c.width} px, ${c.fps} fps)...'
              : 'Encoding optimized GIF...',
        );

        final proc = await _processRunner.start(ffmpegExe, ffmpegArgs);
        _activeProcess = proc;
        await for (final line in proc.outputLines) {
          onLog?.call(line);
          final pct = _ffmpegService.parseProgress(line, request.duration);
          if (pct != null) {
            yield PipelineEncoding(progress: pct, message: line);
          }
        }
        final exitCode = await proc.exitCode;
        _activeProcess = null;

        if (_cancelRequested) {
          yield const PipelineCancelled();
          return;
        }
        if (exitCode != 0) {
          yield PipelineFailed(
            'ffmpeg exited with code $exitCode.',
            detail: 'Check the log drawer for details.',
          );
          return;
        }

        sizeBytes = await File(outputPath).length();
        if (maxBytes == null || sizeBytes <= maxBytes) {
          break;
        }
      }

      if (_cancelRequested) {
        yield const PipelineCancelled();
        return;
      }
      var patched = false;
      if (request.shouldPatchTrailingByte) {
        yield const PipelinePatching();
        patched = await _gifPatcherService.patchFile(outputPath);
        sizeBytes = await File(outputPath).length();
      }

      yield PipelineCompleted(
        outputPath: outputPath,
        sizeBytes: sizeBytes,
        exceedsSteamLimit: sizeBytes > SteamPreset.maxSteamBytes,
        steamPatchApplied: patched,
        sizeTarget: request.sizeTarget,
        start: request.start,
        end: request.end,
      );
    } catch (e) {
      if (_cancelRequested) {
        yield const PipelineCancelled();
      } else {
        yield PipelineFailed(
          'Unexpected error while creating GIF.',
          detail: '$e',
        );
      }
    } finally {
      _activeProcess = null;
      // Delete temp files only if they aren't retained in either clip cache.
      if (tempClipPath != null &&
          !_fullClipCache.values.contains(tempClipPath) &&
          !_draftClipCache.values.contains(tempClipPath)) {
        try {
          final f = File(tempClipPath);
          if (await f.exists()) {
            await f.delete();
          }
        } catch (_) {
          // Best-effort temp cleanup.
        }
      }
    }
  }

  void _storeCachedClip(Map<String, String> cache, String key, String path) {
    // Bound cache to the 3 most recent clips per tier.
    if (cache.length >= 3 && !cache.containsKey(key)) {
      final oldestKey = cache.keys.first;
      final oldestPath = cache.remove(oldestKey);
      if (oldestPath != null && oldestPath != path) {
        try {
          final f = File(oldestPath);
          if (f.existsSync()) f.deleteSync();
        } catch (_) {
          // Best-effort cleanup.
        }
      }
    }
    cache[key] = path;
  }

  Future<String?> _findDownloadedFile(String dirPath, String stem) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) return null;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.basenameWithoutExtension(entity.path) == stem) {
        return entity.path;
      }
    }
    return null;
  }

  static final Set<String> _winReservedNames = {
    'CON',
    'PRN',
    'AUX',
    'NUL',
    'COM1',
    'COM2',
    'COM3',
    'COM4',
    'COM5',
    'COM6',
    'COM7',
    'COM8',
    'COM9',
    'LPT1',
    'LPT2',
    'LPT3',
    'LPT4',
    'LPT5',
    'LPT6',
    'LPT7',
    'LPT8',
    'LPT9',
  };

  String _sanitizeFileName(String raw) {
    final trimmed = raw.trim();
    final base = trimmed.isEmpty ? 'gifikindyr_output' : trimmed;
    final cleaned = base
        .replaceAll(RegExp(r'[\x00-\x1F<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\.gif$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[.\s]+$'), '');
    if (cleaned.isEmpty) return 'gifikindyr_output';
    if (_winReservedNames.contains(cleaned.toUpperCase())) {
      return '${cleaned}_gif';
    }
    return cleaned;
  }
}
