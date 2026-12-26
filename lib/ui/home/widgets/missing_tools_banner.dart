import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/models/tool_status.dart';

/// Top warning banner when required external CLI tools are missing for the active mode.
class MissingToolsBanner extends StatelessWidget {
  const MissingToolsBanner({
    required this.missing,
    required this.hint,
    required this.onCopyHint,
    this.onOpenDependencies,
    super.key,
  });

  final List<ExternalTool> missing;
  final String hint;
  final VoidCallback onCopyHint;
  final VoidCallback? onOpenDependencies;

  @override
  Widget build(BuildContext context) {
    final names = missing.map((t) => t.label).join(' & ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTokens.danger.withValues(alpha: 0.12),
        border: const Border(bottom: BorderSide(color: AppTokens.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, size: 16, color: AppTokens.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Tooltip(
              message: 'Missing $names for this mode. Install with: $hint',
              child: Text(
                'Missing $names for this mode. Install with: $hint',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.textPrimary,
                ),
              ),
            ),
          ),
          TextButton(onPressed: onCopyHint, child: const Text('Copy command')),
          if (onOpenDependencies != null)
            TextButton(
              onPressed: onOpenDependencies,
              child: const Text('Open Dependencies'),
            ),
        ],
      ),
    );
  }
}
