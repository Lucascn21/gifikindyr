import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';

/// Collapsible section for file name, output folder, cookies, and Steam patch.
class AdvancedOutputSection extends StatelessWidget {
  const AdvancedOutputSection({
    required this.viewModel,
    required this.onPickOutputDir,
    super.key,
  });

  final HomeViewModel viewModel;
  final VoidCallback onPickOutputDir;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(top: 16, bottom: 8),
        title: const Text(
          'Output & advanced',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTokens.textMuted,
          ),
        ),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'File name (without .gif)',
              style: TextStyle(fontSize: 11, color: AppTokens.textMuted),
            ),
          ),
          const SizedBox(height: 4),
          TextFormField(
            initialValue: vm.outputName,
            onChanged: vm.setOutputName,
            enabled: !vm.isBusy,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(hintText: 'gifikindyr_output'),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Output folder',
              style: TextStyle(fontSize: 11, color: AppTokens.textMuted),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: vm.outputDir.isEmpty
                      ? 'No folder selected'
                      : vm.outputDir,
                  child: Text(
                    vm.outputDir.isEmpty ? 'No folder selected' : vm.outputDir,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: vm.isBusy ? null : onPickOutputDir,
                child: const Text('Folder'),
              ),
            ],
          ),
          if (vm.inputMode == InputMode.youtube) ...[
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Browser cookies (optional)',
                style: TextStyle(fontSize: 11, color: AppTokens.textMuted),
              ),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue: vm.browserCookies,
              isExpanded: true,
              dropdownColor: AppTokens.bgPanel,
              decoration: const InputDecoration(),
              items: HomeViewModel.browserCookieOptions.map((browser) {
                final label = browser.isEmpty
                    ? 'None'
                    : '${browser[0].toUpperCase()}${browser.substring(1)}';
                return DropdownMenuItem<String>(
                  value: browser,
                  child: Text(label, style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
              onChanged: vm.isBusy
                  ? null
                  : (v) {
                      if (v != null) vm.setBrowserCookies(v);
                    },
            ),
          ],
          if (vm.preset.supportsSteamPatch) ...[
            const SizedBox(height: 12),
            Tooltip(
              message:
                  'Patches GIF trailer byte 0x3B to 0x21 for long Steam showcases',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Steam patch (0x3B → 0x21)',
                  style: TextStyle(fontSize: 12),
                ),
                value: vm.applySteamPatch,
                onChanged: vm.isBusy ? null : vm.setApplySteamPatch,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
