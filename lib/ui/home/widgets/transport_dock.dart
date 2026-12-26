import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../home_viewmodel.dart';
import 'inline_status_summary.dart';
import 'source_form_card.dart';

/// Unified action dock under the preview:
/// Source + Load -> Trim range -> Status + Preview + Export GIF.
class UnifiedTransportDock extends StatefulWidget {
  const UnifiedTransportDock({
    required this.viewModel,
    required this.canExport,
    required this.onPickLocalVideo,
    required this.onExport,
    required this.onOpenFolder,
    super.key,
  });

  final HomeViewModel viewModel;
  final bool canExport;
  final VoidCallback onPickLocalVideo;
  final VoidCallback onExport;
  final VoidCallback onOpenFolder;

  @override
  State<UnifiedTransportDock> createState() => _UnifiedTransportDockState();
}

class _UnifiedTransportDockState extends State<UnifiedTransportDock> {
  late final TextEditingController _startController;
  late final TextEditingController _endController;

  @override
  void initState() {
    super.initState();
    _startController = TextEditingController(text: widget.viewModel.startText);
    _endController = TextEditingController(text: widget.viewModel.endText);
  }

  @override
  void didUpdateWidget(covariant UnifiedTransportDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  void _syncControllers() {
    final vm = widget.viewModel;
    if (_startController.text != vm.startText) {
      _startController.value = TextEditingValue(
        text: vm.startText,
        selection: TextSelection.collapsed(offset: vm.startText.length),
      );
    }
    if (_endController.text != vm.endText) {
      _endController.value = TextEditingValue(
        text: vm.endText,
        selection: TextSelection.collapsed(offset: vm.endText.length),
      );
    }
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final state = vm.pipelineState.value;
    final dur = vm.clipDuration;
    final durLabel = dur == null
        ? 'Invalid range'
        : '${(dur.inMilliseconds / 1000).toStringAsFixed(1)} s';
    final frames = vm.estimatedFrames;
    final framesLabel = frames == null ? '' : ' · ~$frames frames';
    final hasDuration =
        vm.sourceDuration != null && vm.sourceDuration!.inSeconds > 1;

    return Container(
      color: AppTokens.bgPanel,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SourceFormCard(
            viewModel: vm,
            onPickLocalVideo: widget.onPickLocalVideo,
            onProbe: vm.probeSourceDuration,
            isProbing: vm.isProbing,
            hasProbedDuration: vm.isSourceLoaded,
          ),
          if (!vm.isSourceLoaded && vm.validationError != null) ...[
            const SizedBox(height: 8),
            Tooltip(
              message: vm.validationError!,
              child: Text(
                vm.validationError!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppTokens.danger),
              ),
            ),
          ],
          if (vm.isSourceLoaded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'Trim',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 72,
                  child: Semantics(
                    label: 'Trim start time',
                    child: TextField(
                      controller: _startController,
                      onChanged: vm.setStartText,
                      enabled: !vm.isBusy,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFeatures: AppTokens.tabular,
                      ),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        hintText: '00:00',
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'to',
                    style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: Semantics(
                    label: 'Trim end time',
                    child: TextField(
                      controller: _endController,
                      onChanged: vm.setEndText,
                      enabled: !vm.isBusy,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFeatures: AppTokens.tabular,
                      ),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        hintText: '00:05',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (hasDuration) ...[
                  const Text(
                    '00:00',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTokens.textMuted,
                      fontFeatures: AppTokens.tabular,
                    ),
                  ),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final maxSec = vm.sourceDuration!.inSeconds.toDouble();
                        final s =
                            (parseClipTimestamp(vm.startText)?.inSeconds ?? 0)
                                .toDouble()
                                .clamp(0.0, maxSec - 1);
                        final e =
                            (parseClipTimestamp(vm.endText)?.inSeconds ?? 5)
                                .toDouble()
                                .clamp(s + 1, maxSec);
                        return RangeSlider(
                          min: 0,
                          max: maxSec,
                          values: RangeValues(s, e),
                          semanticFormatterCallback: (v) =>
                              formatClipTimestamp(Duration(seconds: v.round())),
                          onChanged: vm.isBusy
                              ? null
                              : (v) => vm.setTrimRangeSeconds(v.start, v.end),
                          onChangeEnd: vm.isBusy
                              ? null
                              : (_) => vm.refreshLocalFrameIfApplicable(),
                        );
                      },
                    ),
                  ),
                  Text(
                    formatClipTimestamp(vm.sourceDuration!),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTokens.textMuted,
                      fontFeatures: AppTokens.tabular,
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else
                  const Spacer(),
                Text(
                  '$durLabel$framesLabel',
                  style: TextStyle(
                    fontSize: 12,
                    color: dur == null ? AppTokens.danger : AppTokens.textMuted,
                    fontFeatures: AppTokens.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InlineStatusSummary(
                    state: state,
                    target: vm.sizeTarget,
                    validationError: vm.validationError,
                    onAutoFit: (widget.canExport && !vm.isBusy)
                        ? () => vm.start(autoFit: true)
                        : null,
                    onOpenFolder: widget.onOpenFolder,
                  ),
                ),
                const SizedBox(width: 12),
                if (vm.isBusy) ...[
                  OutlinedButton(
                    onPressed: vm.cancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  if (vm.isPreviewing) ...[
                    const OutlinedButton(
                      onPressed: null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Previewing...'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const FilledButton(
                      onPressed: null,
                      child: Text('Export GIF'),
                    ),
                  ] else ...[
                    const OutlinedButton(
                      onPressed: null,
                      child: Text('Preview'),
                    ),
                    const SizedBox(width: 8),
                    const FilledButton(
                      onPressed: null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Exporting...'),
                        ],
                      ),
                    ),
                  ],
                ] else ...[
                  Tooltip(
                    message: vm.canPreview
                        ? 'Fast low-res animated preview'
                        : 'Preview matches current trim range',
                    child: OutlinedButton(
                      onPressed: (widget.canExport && vm.canPreview)
                          ? () => vm.start(isDraft: true)
                          : null,
                      child: const Text('Preview'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: widget.canExport ? widget.onExport : null,
                    child: const Text('Export GIF'),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
