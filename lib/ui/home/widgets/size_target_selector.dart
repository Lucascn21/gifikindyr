import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/models/steam_preset.dart';

/// Compact 3-way selector for GIF output size targets.
class SizeTargetSelector extends StatelessWidget {
  const SizeTargetSelector({
    required this.selected,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final SizeTarget selected;
  final bool enabled;
  final ValueChanged<SizeTarget> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: SizeTarget.values.map((target) {
        final isSelected = selected == target;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: target == SizeTarget.values.last ? 0 : 4,
            ),
            child: Semantics(
              button: true,
              selected: isSelected,
              enabled: enabled,
              label: 'Size target ${target.label}',
              child: Material(
                color: isSelected ? AppTokens.bgHover : AppTokens.bgInput,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  side: BorderSide(
                    color: !enabled
                        ? AppTokens.border
                        : isSelected
                        ? AppTokens.accent
                        : AppTokens.outline,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  focusColor: AppTokens.accent.withValues(alpha: 0.2),
                  onTap: enabled ? () => onChanged(target) : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 32),
                    child: Center(
                      child: Text(
                        target.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: !enabled
                              ? AppTokens.textMuted.withValues(alpha: 0.5)
                              : isSelected
                              ? AppTokens.textPrimary
                              : AppTokens.textMuted,
                          fontFeatures: AppTokens.tabular,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
