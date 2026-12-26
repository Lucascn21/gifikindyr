import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import 'stage_backdrop.dart';
import 'wavy_progress_bar.dart';

/// Minimal M3 Expressive loading overlay displayed during preview/export jobs.
class StageProgressView extends StatelessWidget {
  const StageProgressView({
    required this.title,
    required this.progress,
    this.thumbnailUrl,
    this.localFramePath,
    super.key,
  });

  final String title;
  final double? progress;
  final String? thumbnailUrl;
  final String? localFramePath;

  @override
  Widget build(BuildContext context) {
    final pct = progress == null ? null : '${(progress! * 100).round()}%';
    final backdrop = buildStageBackdrop(
      localFramePath: localFramePath,
      thumbnailUrl: thumbnailUrl,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (backdrop != null) ...[
          Opacity(opacity: 0.25, child: backdrop),
          Container(color: AppTokens.bgStage.withValues(alpha: 0.55)),
        ],
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    if (pct != null)
                      Text(
                        pct,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.accent,
                          fontFeatures: AppTokens.tabular,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                M3EWavyProgressBar(value: progress),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
