import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';

/// Two-option segmented switch between YouTube URL and local video file modes.
class InputModeToggle extends StatelessWidget {
  const InputModeToggle({
    required this.selected,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final InputMode selected;
  final bool enabled;
  final ValueChanged<InputMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTokens.bgInput,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(
          color: enabled ? AppTokens.outline : AppTokens.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegOption(
            label: 'YouTube',
            active: selected == InputMode.youtube,
            enabled: enabled,
            onTap: enabled ? () => onChanged(InputMode.youtube) : null,
          ),
          _SegOption(
            label: 'Local',
            active: selected == InputMode.localFile,
            enabled: enabled,
            onTap: enabled ? () => onChanged(InputMode.localFile) : null,
          ),
        ],
      ),
    );
  }
}

class _SegOption extends StatelessWidget {
  const _SegOption({
    required this.label,
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      enabled: enabled,
      label: label,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: !enabled
                        ? AppTokens.textMuted.withValues(alpha: 0.5)
                        : active
                        ? AppTokens.textPrimary
                        : AppTokens.textMuted,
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
