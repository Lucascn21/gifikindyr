import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import 'stage_backdrop.dart';

/// Empty/loaded source preview guide shown before rendering a GIF.
class StageIdleFrame extends StatelessWidget {
  const StageIdleFrame({
    required this.label,
    required this.widthPx,
    required this.startText,
    required this.endText,
    required this.showSideStrip,
    this.title,
    this.thumbnailUrl,
    this.localFramePath,
    super.key,
  });

  final String label;
  final int widthPx;
  final String startText;
  final String endText;
  final bool showSideStrip;
  final String? title;
  final String? thumbnailUrl;
  final String? localFramePath;

  @override
  Widget build(BuildContext context) {
    final backdrop = buildStageBackdrop(
      localFramePath: localFramePath,
      thumbnailUrl: thumbnailUrl,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 440,
            height: 248,
            decoration: BoxDecoration(
              gradient: const RadialGradient(
                center: Alignment(-0.4, -0.35),
                radius: 1.1,
                colors: [Color(0xFF3A2F26), Color(0xFF1A1918)],
              ),
              border: Border.all(
                color: AppTokens.accent.withValues(alpha: 0.65),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (backdrop != null) Opacity(opacity: 0.88, child: backdrop),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: backdrop == null
                        ? null
                        : LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.72),
                            ],
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        color: Colors.black.withValues(alpha: 0.6),
                        child: Text(
                          thumbnailUrl != null && localFramePath == null
                              ? '$label · $widthPx px · Video thumbnail'
                              : '$label · $widthPx px',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTokens.textPrimary,
                            fontFeatures: AppTokens.tabular,
                          ),
                        ),
                      ),
                      if (backdrop == null)
                        const Center(
                          child: Text(
                            'Paste a link or choose a local video',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTokens.textMuted,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title ?? 'Paste a URL or pick a local clip',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: title != null
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: title != null
                                    ? AppTokens.textPrimary
                                    : AppTokens.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$startText → $endText',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTokens.textPrimary,
                              fontFeatures: AppTokens.tabular,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showSideStrip) ...[
            const SizedBox(width: 8),
            Container(
              width: 88,
              height: 248,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTokens.bgPanel.withValues(alpha: 0.4),
                border: Border.all(color: AppTokens.outline),
              ),
              child: const Text(
                'Side\n100 px',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.33,
                  color: AppTokens.textMuted,
                  fontFeatures: AppTokens.tabular,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
