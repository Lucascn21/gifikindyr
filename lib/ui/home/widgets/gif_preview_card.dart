import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/events/pipeline_event.dart';
import '../../../domain/models/steam_preset.dart';
import '../home_viewmodel.dart';
import 'draft_preview_overlay.dart';
import 'preview_mode_switch.dart';
import 'stage_idle_frame.dart';
import 'stage_progress_view.dart';

class GifPreviewStage extends StatelessWidget {
  const GifPreviewStage({
    required this.state,
    required this.preset,
    required this.previewMode,
    required this.effectiveWidth,
    required this.fps,
    required this.startText,
    required this.endText,
    required this.onTogglePreviewMode,
    this.sourceTitle,
    this.sourceThumbnailUrl,
    this.localPreviewFramePath,
    this.isDraftOutdated = false,
    this.isExportOutdated = false,
    this.isDraftJob = false,
    this.onRefreshDraft,
    this.onOpenFolder,
    super.key,
  });

  final PipelineEvent state;
  final SteamPreset preset;
  final StagePreviewMode previewMode;
  final int effectiveWidth;
  final int fps;
  final String startText;
  final String endText;
  final String? sourceTitle;
  final String? sourceThumbnailUrl;
  final String? localPreviewFramePath;
  final bool isDraftOutdated;
  final bool isExportOutdated;
  final bool isDraftJob;
  final VoidCallback? onRefreshDraft;
  final ValueChanged<StagePreviewMode> onTogglePreviewMode;
  final VoidCallback? onOpenFolder;

  @override
  Widget build(BuildContext context) {
    final showSteamGuide =
        preset.isSteam && previewMode == StagePreviewMode.steamShowcase;

    return Column(
      children: [
        Material(
          color: AppTokens.bgBase,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTokens.border)),
            ),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    '${preset.label}  ·  $effectiveWidth px  ·  $fps fps',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textMuted,
                      fontFeatures: AppTokens.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (preset.isSteam)
                  PreviewModeSwitch(
                    mode: previewMode,
                    onChanged: onTogglePreviewMode,
                  ),
                if (state is PipelineCompleted && onOpenFolder != null) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onOpenFolder,
                    child: const Text('Open folder'),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            color: AppTokens.bgStage,
            padding: const EdgeInsets.all(16),
            child: Center(
              child: switch (state) {
                PipelineCompleted(
                  :final outputPath,
                  :final start,
                  :final end,
                ) =>
                  Stack(
                    alignment: Alignment.topLeft,
                    children: [
                      Center(
                        child: RepaintBoundary(
                          child: Opacity(
                            opacity: isExportOutdated ? 0.62 : 1.0,
                            child: Image.file(
                              File(outputPath),
                              key: ValueKey(
                                '${outputPath}_${File(outputPath).existsSync() ? File(outputPath).statSync().modified.millisecondsSinceEpoch : 0}',
                              ),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Text(
                                'Could not load GIF preview.',
                                style: TextStyle(color: AppTokens.textMuted),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (isExportOutdated && start != null && end != null)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.bgStage.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusSm,
                              ),
                              border: Border.all(
                                color: AppTokens.warn.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Text(
                              'Outdated · exported ${formatClipTimestamp(start)} → ${formatClipTimestamp(end)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTokens.warn,
                                fontFeatures: AppTokens.tabular,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                PipelineDraftReady(
                  :final draftPath,
                  :final width,
                  :final fps,
                  :final start,
                  :final end,
                ) =>
                  DraftPreviewOverlay(
                    draftPath: draftPath,
                    width: width,
                    fps: fps,
                    start: start,
                    end: end,
                    isOutdated: isDraftOutdated,
                    onRefreshDraft: onRefreshDraft,
                  ),
                PipelineDownloading(:final progress) => StageProgressView(
                  title: isDraftJob ? 'Previewing' : 'Exporting',
                  progress: progress,
                  thumbnailUrl: sourceThumbnailUrl,
                  localFramePath: localPreviewFramePath,
                ),
                PipelineEncoding(:final progress) => StageProgressView(
                  title: isDraftJob ? 'Previewing' : 'Exporting',
                  progress: progress,
                  thumbnailUrl: sourceThumbnailUrl,
                  localFramePath: localPreviewFramePath,
                ),
                PipelinePatching() => StageProgressView(
                  title: 'Exporting',
                  progress: null,
                  thumbnailUrl: sourceThumbnailUrl,
                  localFramePath: localPreviewFramePath,
                ),
                PipelineFailed(:final message, :final detail) =>
                  SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppTokens.danger,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTokens.textPrimary),
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            detail,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AppTokens.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                PipelineCancelled() => const Text(
                  'Export cancelled.',
                  style: TextStyle(color: AppTokens.textMuted),
                ),
                PipelineIdle() => StageIdleFrame(
                  label: preset.label,
                  widthPx: effectiveWidth,
                  startText: startText,
                  endText: endText,
                  title: sourceTitle,
                  thumbnailUrl: sourceThumbnailUrl,
                  localFramePath: localPreviewFramePath,
                  showSideStrip:
                      showSteamGuide && preset == SteamPreset.artworkMain,
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Kept for focused widget tests verifying size target badges directly.
class GifPreviewCard extends StatelessWidget {
  const GifPreviewCard({
    required this.result,
    required this.onOpenFolder,
    super.key,
  });

  final PipelineCompleted result;
  final VoidCallback onOpenFolder;

  @override
  Widget build(BuildContext context) {
    final maxBytes = result.sizeTarget.maxBytes ?? SteamPreset.maxSteamBytes;
    final sizeMb = (result.sizeBytes / (1024 * 1024)).toStringAsFixed(2);
    final isOk = result.sizeBytes <= maxBytes;
    final targetLabel = result.sizeTarget.label;
    final label = isOk
        ? 'Within $targetLabel ($sizeMb MB)'
        : 'Over $targetLabel ($sizeMb MB)';

    return Container(
      padding: const EdgeInsets.all(12),
      color: AppTokens.bgPanel,
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(color: isOk ? AppTokens.ok : AppTokens.warn),
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: onOpenFolder,
            child: const Text('Open folder'),
          ),
        ],
      ),
    );
  }
}
