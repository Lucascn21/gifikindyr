import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/events/pipeline_event.dart';
import '../../../domain/models/steam_preset.dart';

/// Compact status summary shown next to Preview / Export GIF in the transport dock.
class InlineStatusSummary extends StatelessWidget {
  const InlineStatusSummary({
    required this.state,
    required this.target,
    required this.validationError,
    required this.onOpenFolder,
    this.onAutoFit,
    super.key,
  });

  final PipelineEvent state;
  final SizeTarget target;
  final String? validationError;
  final VoidCallback? onAutoFit;
  final VoidCallback onOpenFolder;

  @override
  Widget build(BuildContext context) {
    if (validationError != null) {
      return Tooltip(
        message: validationError!,
        child: Text(
          validationError!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppTokens.danger),
        ),
      );
    }

    if (state case PipelineCompleted(:final sizeBytes, :final exceedsTarget)) {
      final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(2);
      final maxBytes = target.maxBytes;
      final label = maxBytes == null
          ? 'Exported ($sizeMb MB)'
          : exceedsTarget
          ? 'Over ${target.label} ($sizeMb MB)'
          : 'Within ${target.label} ($sizeMb MB)';
      final color = exceedsTarget ? AppTokens.warn : AppTokens.ok;
      return Row(
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: AppTokens.tabular,
              ),
            ),
          ),
          if (exceedsTarget && onAutoFit != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onAutoFit,
              child: Text('Auto-fit ${target.label}'),
            ),
          ],
          const SizedBox(width: 4),
          TextButton(onPressed: onOpenFolder, child: const Text('Open folder')),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}
