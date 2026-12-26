import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/models/steam_preset.dart';
import '../home_viewmodel.dart';
import 'advanced_output_section.dart';
import 'size_target_selector.dart';

/// Compact inspector controls with progressive disclosure for advanced options.
class PresetSelector extends StatelessWidget {
  const PresetSelector({
    required this.viewModel,
    required this.onPickOutputDir,
    super.key,
  });

  final HomeViewModel viewModel;
  final VoidCallback onPickOutputDir;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Output preset',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<SteamPreset>(
          initialValue: vm.preset,
          isExpanded: true,
          dropdownColor: AppTokens.bgPanel,
          decoration: const InputDecoration(),
          items: SteamPreset.values.map((preset) {
            final group = preset.isSteam ? 'Steam' : 'General';
            return DropdownMenuItem<SteamPreset>(
              value: preset,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${preset.label} ($group)',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    preset == SteamPreset.custom
                        ? 'Free'
                        : '${preset.width} px',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textMuted,
                      fontFeatures: AppTokens.tabular,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: vm.isBusy
              ? null
              : (val) {
                  if (val != null) vm.setPreset(val);
                },
        ),
        if (vm.preset == SteamPreset.custom) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'Width',
                style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
              ),
              const Spacer(),
              Text(
                '${vm.customWidth} px',
                style: const TextStyle(
                  fontSize: 12,
                  fontFeatures: AppTokens.tabular,
                ),
              ),
            ],
          ),
          Slider(
            min: 64,
            max: 1920,
            divisions: 116,
            value: vm.customWidth.toDouble().clamp(64, 1920),
            semanticFormatterCallback: (v) => '${v.round()} pixels',
            onChanged: vm.isBusy ? null : (v) => vm.setCustomWidth(v.round()),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            const Text(
              'Frame rate',
              style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
            ),
            const Spacer(),
            Text(
              '${vm.fps} fps',
              style: const TextStyle(
                fontSize: 12,
                color: AppTokens.textPrimary,
                fontFeatures: AppTokens.tabular,
              ),
            ),
          ],
        ),
        Slider(
          min: 10,
          max: 30,
          divisions: 20,
          value: vm.fps.toDouble(),
          semanticFormatterCallback: (v) => '${v.round()} frames per second',
          onChanged: vm.isBusy ? null : (v) => vm.setFps(v.round()),
        ),
        const SizedBox(height: 12),
        const Text(
          'Size target',
          style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
        ),
        const SizedBox(height: 8),
        SizeTargetSelector(
          selected: vm.sizeTarget,
          enabled: !vm.isBusy,
          onChanged: vm.setSizeTarget,
        ),
        const SizedBox(height: 12),
        AdvancedOutputSection(viewModel: vm, onPickOutputDir: onPickOutputDir),
      ],
    );
  }
}
