import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';
import 'input_mode_toggle.dart';

/// Compact horizontal source row placed inside the transport dock under the preview.
class SourceFormCard extends StatelessWidget {
  const SourceFormCard({
    required this.viewModel,
    required this.onPickLocalVideo,
    this.onProbe,
    this.isProbing = false,
    this.hasProbedDuration = false,
    super.key,
  });

  final HomeViewModel viewModel;
  final VoidCallback onPickLocalVideo;
  final VoidCallback? onProbe;
  final bool isProbing;
  final bool hasProbedDuration;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return Row(
      children: [
        InputModeToggle(
          selected: vm.inputMode,
          enabled: !vm.isBusy,
          onChanged: vm.setInputMode,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: vm.inputMode == InputMode.youtube
              ? TextFormField(
                  initialValue: vm.url,
                  onChanged: vm.setUrl,
                  onFieldSubmitted: (_) {
                    if (!vm.isBusy && !isProbing) onProbe?.call();
                  },
                  enabled: !vm.isBusy,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'https://www.youtube.com/watch?v=...',
                    prefixIcon: Icon(
                      Icons.link,
                      size: 16,
                      color: AppTokens.textMuted,
                    ),
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.bgInput,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                          border: Border.all(color: AppTokens.outline),
                        ),
                        child: Text(
                          vm.localFilePath.isEmpty
                              ? 'Choose a local video file (MP4, WebM, MKV, MOV)'
                              : vm.localFilePath,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: vm.localFilePath.isEmpty
                                ? AppTokens.textMuted
                                : AppTokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: vm.isBusy ? null : onPickLocalVideo,
                      child: const Text('Browse'),
                    ),
                  ],
                ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: vm.canLoad
              ? 'Load video info, duration, and preview'
              : 'Already loaded — change source to reload',
          child: OutlinedButton(
            onPressed: vm.canLoad ? onProbe : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isProbing) ...[
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  isProbing
                      ? 'Loading...'
                      : hasProbedDuration
                      ? 'Loaded'
                      : 'Load',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
