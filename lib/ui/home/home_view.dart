import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_theme.dart';
import '../../domain/events/pipeline_event.dart';
import '../../domain/models/tool_status.dart';
import '../settings/settings_viewmodel.dart';
import 'home_viewmodel.dart';
import 'widgets/gif_preview_card.dart';
import 'widgets/missing_tools_banner.dart';
import 'widgets/preset_selector.dart';
import 'widgets/progress_log_panel.dart';
import 'widgets/transport_dock.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    required this.viewModel,
    this.settingsViewModel,
    this.onOpenDependencies,
    super.key,
  });

  final HomeViewModel viewModel;
  final SettingsViewModel? settingsViewModel;
  final VoidCallback? onOpenDependencies;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  @override
  void initState() {
    super.initState();
    unawaited(_initPreferencesAndDir());
  }

  Future<void> _initPreferencesAndDir() async {
    await widget.viewModel.loadPreferences();
    if (widget.viewModel.outputDir.isNotEmpty) return;
    try {
      final dir =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
      if (mounted) {
        widget.viewModel.setOutputDir(dir.path);
      }
    } catch (_) {
      // Ignore in headless test environments.
    }
  }

  Future<void> _pickLocalVideo() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'webm', 'mkv', 'mov'],
    );
    if (!mounted || files.isEmpty) return;
    final path = files.first.path;
    if (path != null) {
      widget.viewModel.setLocalFilePath(path);
    }
  }

  Future<void> _pickOutputDir() async {
    final uri = await FilePicker.pickDirectory();
    if (mounted && uri != null && uri.scheme == 'file') {
      widget.viewModel.setOutputDir(uri.toFilePath());
    }
  }

  Future<void> _openOutputFolder(String gifPath) async {
    final dirPath = File(gifPath).parent.path;
    await launchUrl(Uri.directory(dirPath));
  }

  Future<void> _copyText(String text, String toast) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(toast), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _confirmAndExport(HomeViewModel vm) async {
    final targetPath = vm.targetOutputPath;
    final exists =
        vm.outputDir.trim().isNotEmpty && await File(targetPath).exists();
    final dur = vm.clipDuration;
    final isLong = dur != null && dur > const Duration(seconds: 15);

    if (!exists && !isLong) {
      await FileImage(File(targetPath)).evict();
      await vm.start();
      return;
    }
    if (!mounted) return;

    final reasons = <String>[
      if (exists) 'The output file already exists and will be overwritten.',
      if (isLong)
        'This clip is ${(dur.inMilliseconds / 1000).toStringAsFixed(1)} s long and may take longer or exceed the size target.',
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(exists ? 'Overwrite existing GIF?' : 'Export long clip?'),
        content: Text(reasons.join('\n\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(exists ? 'Overwrite & export' : 'Export anyway'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await FileImage(File(targetPath)).evict();
      await vm.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final settings = widget.settingsViewModel;
    final listenable = settings == null ? vm : Listenable.merge([vm, settings]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final missingTools = <ExternalTool>[];
        if (settings != null && settings.statuses.isNotEmpty) {
          if (!settings.isFfmpegReady) missingTools.add(ExternalTool.ffmpeg);
          if (vm.inputMode == InputMode.youtube && !settings.isYtDlpReady) {
            missingTools.add(ExternalTool.ytDlp);
          }
        }
        final canExport = missingTools.isEmpty;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter, control: true): () {
              if (canExport &&
                  vm.isSourceLoaded &&
                  vm.isTrimValid &&
                  !vm.isBusy) {
                unawaited(_confirmAndExport(vm));
              }
            },
          },
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    if (missingTools.isNotEmpty)
                      MissingToolsBanner(
                        missing: missingTools,
                        hint: settings!.installHint(missingTools.first),
                        onCopyHint: () => _copyText(
                          settings.installHint(missingTools.first),
                          'Install command copied',
                        ),
                        onOpenDependencies: widget.onOpenDependencies,
                      ),
                    Expanded(
                      child: ValueListenableBuilder<PipelineEvent>(
                        valueListenable: vm.pipelineState,
                        builder: (context, state, _) {
                          return GifPreviewStage(
                            state: state,
                            preset: vm.preset,
                            previewMode: vm.previewMode,
                            effectiveWidth: vm.effectiveWidth,
                            fps: vm.fps,
                            startText: vm.startText,
                            endText: vm.endText,
                            sourceTitle: vm.sourceTitle,
                            sourceThumbnailUrl: vm.sourceThumbnailUrl,
                            localPreviewFramePath: vm.localPreviewFramePath,
                            isDraftOutdated: vm.isDraftOutdated,
                            isExportOutdated: vm.isExportOutdated,
                            isDraftJob: vm.isDraftJob,
                            onRefreshDraft: canExport && !vm.isBusy
                                ? () => vm.start(isDraft: true)
                                : null,
                            onTogglePreviewMode: vm.setPreviewMode,
                            onOpenFolder: state is PipelineCompleted
                                ? () => _openOutputFolder(state.outputPath)
                                : null,
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    UnifiedTransportDock(
                      viewModel: vm,
                      canExport: canExport,
                      onPickLocalVideo: _pickLocalVideo,
                      onExport: () => _confirmAndExport(vm),
                      onOpenFolder: () {
                        final state = vm.pipelineState.value;
                        if (state is PipelineCompleted) {
                          unawaited(_openOutputFolder(state.outputPath));
                        }
                      },
                    ),
                    const Divider(),
                    ProgressLogPanel(
                      pipelineState: vm.pipelineState,
                      logs: vm.logs,
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              SizedBox(
                width: 280,
                child: Material(
                  color: AppTokens.bgPanel,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: PresetSelector(
                            viewModel: vm,
                            onPickOutputDir: _pickOutputDir,
                          ),
                        ),
                      ),
                      if (vm.preset.isSteam) ...[
                        const Divider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Steam showcase helpers',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTokens.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _copyText(
                                      HomeViewModel.steamConsoleSnippet,
                                      'Steam console snippet copied',
                                    ),
                                    child: const Text('Copy snippet'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => launchUrl(
                                      Uri.parse(HomeViewModel.steamUploadUrl),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    child: const Text('Upload page'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
