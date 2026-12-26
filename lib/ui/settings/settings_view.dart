import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../domain/models/tool_status.dart';
import 'settings_viewmodel.dart';
import 'widgets/tool_status_row.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({required this.viewModel, super.key});

  final SettingsViewModel viewModel;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  Future<void> _pickBinary(ExternalTool tool) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path != null) {
      await widget.viewModel.setManualOverride(tool, path);
    }
  }

  Future<void> _copyCommand(String cmd) async {
    await Clipboard.setData(ClipboardData(text: cmd));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Install command copied'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'External dependencies',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: vm.isLoading ? null : vm.refresh,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Re-scan'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: vm.isLoading ? null : vm.updateYtDlp,
                        icon: const Icon(Icons.system_update_alt, size: 16),
                        label: const Text('Update yt-dlp'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Gifikindyr resolves binaries from manual overrides, system PATH, OS package folders, or its own SHA-256 verified directory. Local video exports only require ffmpeg.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTokens.textMuted,
                    ),
                  ),
                  if (vm.statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTokens.bgPanel,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(color: AppTokens.outline),
                      ),
                      child: Row(
                        children: [
                          if (vm.isLoading) ...[
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              vm.statusMessage!,
                              style: const TextStyle(fontSize: 12, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Divider(),
                  for (final tool in ExternalTool.values) ...[
                    ToolStatusRow(
                      tool: tool,
                      status: vm.statuses[tool],
                      installHint: vm.installHint(tool),
                      isLoading: vm.isLoading,
                      onCopyHint: () => _copyCommand(vm.installHint(tool)),
                      onPickOverride: () => _pickBinary(tool),
                      onClearOverride: vm.overrideFor(tool) == null
                          ? null
                          : () => vm.setManualOverride(tool, null),
                      onDownloadManaged: tool == ExternalTool.ytDlp
                          ? vm.downloadManagedYtDlp
                          : null,
                    ),
                    const Divider(),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
