import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../domain/events/pipeline_event.dart';

class ProgressLogPanel extends StatefulWidget {
  const ProgressLogPanel({
    required this.pipelineState,
    required this.logs,
    super.key,
  });

  final ValueListenable<PipelineEvent> pipelineState;
  final ValueListenable<List<String>> logs;

  @override
  State<ProgressLogPanel> createState() => _ProgressLogPanelState();
}

class _ProgressLogPanelState extends State<ProgressLogPanel> {
  final ValueNotifier<bool> _expanded = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxLogHeight = math.min(
      128.0,
      MediaQuery.sizeOf(context).height * 0.2,
    );

    return Material(
      color: AppTokens.bgPanel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _expanded,
            builder: (context, open, _) {
              return Semantics(
                button: true,
                expanded: open,
                label: 'Toggle console log',
                child: InkWell(
                  focusColor: AppTokens.accent.withValues(alpha: 0.2),
                  onTap: () => _expanded.value = !open,
                  child: SizedBox(
                    height: 36,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          ValueListenableBuilder<PipelineEvent>(
                            valueListenable: widget.pipelineState,
                            builder: (context, state, _) {
                              final isError = state is PipelineFailed;
                              final text = switch (state) {
                                PipelineIdle() => 'Idle',
                                PipelineDownloading() => 'Downloading clip...',
                                PipelineEncoding() => 'Encoding GIF...',
                                PipelinePatching() =>
                                  'Patching trailer byte...',
                                PipelineDraftReady() => 'Preview ready',
                                PipelineCompleted() => 'Export finished',
                                PipelineCancelled() => 'Cancelled',
                                PipelineFailed(:final message) => message,
                              };
                              return Expanded(
                                child: Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isError
                                        ? AppTokens.danger
                                        : AppTokens.textMuted,
                                  ),
                                ),
                              );
                            },
                          ),
                          Row(
                            children: [
                              const Text(
                                'Console log',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTokens.textMuted,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                open
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_up,
                                size: 16,
                                color: AppTokens.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _expanded,
            builder: (context, open, _) {
              if (!open) return const SizedBox.shrink();
              return Container(
                height: maxLogHeight,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppTokens.bgStage,
                  border: Border(top: BorderSide(color: AppTokens.border)),
                ),
                padding: const EdgeInsets.all(12),
                child: ValueListenableBuilder<List<String>>(
                  valueListenable: widget.logs,
                  builder: (context, lines, _) {
                    return SingleChildScrollView(
                      child: SelectableText(
                        lines.isEmpty ? 'No output yet.' : lines.join('\n'),
                        style: const TextStyle(
                          fontFamily: 'Cascadia Mono',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 11,
                          color: AppTokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
