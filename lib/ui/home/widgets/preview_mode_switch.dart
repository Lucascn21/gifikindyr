import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';

/// Compact toggle switching the preview stage between Raw and Steam showcase guide.
class PreviewModeSwitch extends StatelessWidget {
  const PreviewModeSwitch({
    required this.mode,
    required this.onChanged,
    super.key,
  });

  final StagePreviewMode mode;
  final ValueChanged<StagePreviewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: AppTokens.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniTab(
            label: 'Raw',
            tooltip: 'Show raw preview frame',
            active: mode == StagePreviewMode.raw,
            onTap: () => onChanged(StagePreviewMode.raw),
          ),
          _MiniTab(
            label: 'Steam',
            tooltip: 'Show Steam showcase guide',
            active: mode == StagePreviewMode.steamShowcase,
            onTap: () => onChanged(StagePreviewMode.steamShowcase),
          ),
        ],
      ),
    );
  }
}

class _MiniTab extends StatelessWidget {
  const _MiniTab({
    required this.label,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: active ? AppTokens.bgHover : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            focusColor: AppTokens.accent.withValues(alpha: 0.2),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: active
                          ? AppTokens.textPrimary
                          : AppTokens.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
