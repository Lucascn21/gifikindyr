import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';

/// Displays a rendered low-res preview GIF with outdated state & refresh CTA.
class DraftPreviewOverlay extends StatelessWidget {
  const DraftPreviewOverlay({
    required this.draftPath,
    required this.width,
    required this.fps,
    required this.start,
    required this.end,
    required this.isOutdated,
    this.onRefreshDraft,
    super.key,
  });

  final String draftPath;
  final int width;
  final int fps;
  final Duration start;
  final Duration end;
  final bool isOutdated;
  final VoidCallback? onRefreshDraft;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topLeft,
      children: [
        Center(
          child: RepaintBoundary(
            child: Opacity(
              opacity: isOutdated ? 0.58 : 1.0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Image.file(
                  File(draftPath),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'Could not load draft preview.',
                    style: TextStyle(color: AppTokens.textMuted),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.bgStage.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: isOutdated
                          ? AppTokens.warn.withValues(alpha: 0.7)
                          : AppTokens.outline,
                    ),
                  ),
                  child: Text(
                    isOutdated
                        ? 'Outdated · preview is ${formatClipTimestamp(start)} → ${formatClipTimestamp(end)}'
                        : 'Preview · ${formatClipTimestamp(start)} → ${formatClipTimestamp(end)} · $width px · $fps fps',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isOutdated
                          ? AppTokens.warn
                          : AppTokens.textPrimary,
                      fontFeatures: AppTokens.tabular,
                    ),
                  ),
                ),
              ),
              if (isOutdated && onRefreshDraft != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: onRefreshDraft,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTokens.bgStage.withValues(alpha: 0.85),
                  ),
                  child: const Text('Refresh preview'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
