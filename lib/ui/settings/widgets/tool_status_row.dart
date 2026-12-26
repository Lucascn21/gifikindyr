import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/models/tool_status.dart';

/// Displays status, version, install hint, and actions for one external CLI tool.
class ToolStatusRow extends StatelessWidget {
  const ToolStatusRow({
    required this.tool,
    required this.status,
    required this.installHint,
    required this.isLoading,
    required this.onCopyHint,
    required this.onPickOverride,
    this.onClearOverride,
    this.onDownloadManaged,
    super.key,
  });

  final ExternalTool tool;
  final ToolStatus? status;
  final String installHint;
  final bool isLoading;
  final VoidCallback onCopyHint;
  final VoidCallback onPickOverride;
  final VoidCallback? onClearOverride;
  final VoidCallback? onDownloadManaged;

  @override
  Widget build(BuildContext context) {
    final isChecking = status == null;
    final found = status?.isFound ?? false;
    final outdated = status?.isOutdated ?? false;
    final color = isChecking
        ? AppTokens.textMuted
        : !found
        ? AppTokens.danger
        : outdated
        ? AppTokens.warn
        : AppTokens.ok;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      tool.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      isChecking ? 'Checking...' : status!.sourceLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTokens.textMuted,
                      ),
                    ),
                    if (outdated)
                      const Text(
                        'Outdated (> 90 days)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.warn,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (isChecking)
                  const Text(
                    'Scanning system paths...',
                    style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
                  )
                else if (found) ...[
                  SelectableText(
                    status!.executablePath!,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTokens.textMuted,
                    ),
                  ),
                  if (status?.version != null) ...[
                    const SizedBox(height: 4),
                    SelectableText(
                      status!.version!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppTokens.textMuted,
                        fontFeatures: AppTokens.tabular,
                      ),
                    ),
                  ],
                ] else ...[
                  SelectableText(
                    'Not found. Suggested install: $installHint',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTokens.danger,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: isLoading ? null : onCopyHint,
                        child: const Text('Copy command'),
                      ),
                      if (onDownloadManaged != null)
                        OutlinedButton(
                          onPressed: isLoading ? null : onDownloadManaged,
                          child: const Text('Download verified (SHA-256)'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (onClearOverride != null) ...[
            Tooltip(
              message: 'Clear manual path and return to auto-detection',
              child: TextButton(
                onPressed: isLoading ? null : onClearOverride,
                child: const Text('Auto'),
              ),
            ),
            const SizedBox(width: 4),
          ],
          OutlinedButton(
            onPressed: isLoading ? null : onPickOverride,
            child: const Text('Locate...'),
          ),
        ],
      ),
    );
  }
}
