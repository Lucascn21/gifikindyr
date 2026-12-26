import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/models/tool_status.dart';
import '../ui/home/home_view.dart';
import '../ui/settings/settings_view.dart';
import '../ui/settings/settings_viewmodel.dart';
import 'app_theme.dart';
import 'di.dart';

class GifikindyrApp extends StatelessWidget {
  const GifikindyrApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gifikindyr',
      debugShowCheckedModeBanner: false,
      theme: AppTokens.buildTheme(),
      home: _AppShell(dependencies: dependencies),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  final ValueNotifier<int> _tabIndex = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    widget.dependencies.settingsViewModel.refresh();
  }

  @override
  void dispose() {
    _tabIndex.dispose();
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeVm = widget.dependencies.homeViewModel;
    final settingsVm = widget.dependencies.settingsViewModel;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
            _tabIndex.value = 0,
        const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
            _tabIndex.value = 1,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (homeVm.isBusy) homeVm.cancel();
        },
      },
      child: Focus(
        autofocus: true,
        child: ValueListenableBuilder<int>(
          valueListenable: _tabIndex,
          builder: (context, index, _) {
            return Scaffold(
              body: Column(
                children: [
                  _TopBar(
                    selectedIndex: index,
                    onSelect: (value) => _tabIndex.value = value,
                    settingsViewModel: settingsVm,
                  ),
                  const Divider(),
                  Expanded(
                    child: IndexedStack(
                      index: index,
                      children: [
                        ExcludeFocus(
                          excluding: index != 0,
                          child: HomeView(
                            viewModel: homeVm,
                            settingsViewModel: settingsVm,
                            onOpenDependencies: () => _tabIndex.value = 1,
                          ),
                        ),
                        ExcludeFocus(
                          excluding: index != 1,
                          child: SettingsView(viewModel: settingsVm),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.settingsViewModel,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final SettingsViewModel settingsViewModel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTokens.bgPanel,
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTokens.accent,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.accentFg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Gifikindyr',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.25,
                  color: AppTokens.textPrimary,
                ),
              ),
              const SizedBox(width: 20),
              _TopTab(
                label: 'Studio',
                tooltip: 'Studio (Ctrl+1)',
                selected: selectedIndex == 0,
                onTap: () => onSelect(0),
              ),
              const SizedBox(width: 4),
              _TopTab(
                label: 'Dependencies',
                tooltip: 'Dependencies (Ctrl+2)',
                selected: selectedIndex == 1,
                onTap: () => onSelect(1),
              ),
              const Spacer(),
              ListenableBuilder(
                listenable: settingsViewModel,
                builder: (context, _) {
                  final yt = settingsViewModel.statuses[ExternalTool.ytDlp];
                  final ff = settingsViewModel.statuses[ExternalTool.ffmpeg];
                  return Row(
                    children: [
                      _ToolBadge(
                        label: yt == null
                            ? 'yt-dlp'
                            : !yt.isFound
                            ? 'yt-dlp missing'
                            : yt.isOutdated
                            ? 'yt-dlp update'
                            : 'yt-dlp ready',
                        color: yt == null
                            ? AppTokens.textMuted
                            : !yt.isFound
                            ? AppTokens.danger
                            : yt.isOutdated
                            ? AppTokens.warn
                            : AppTokens.ok,
                        tooltip: 'Open Dependencies to manage yt-dlp',
                        onTap: () => onSelect(1),
                      ),
                      const SizedBox(width: 12),
                      _ToolBadge(
                        label: ff == null
                            ? 'ffmpeg'
                            : ff.isFound
                            ? 'ffmpeg ready'
                            : 'ffmpeg missing',
                        color: ff == null
                            ? AppTokens.textMuted
                            : ff.isFound
                            ? AppTokens.ok
                            : AppTokens.danger,
                        tooltip: 'Open Dependencies to manage ffmpeg',
                        onTap: () => onSelect(1),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: selected ? AppTokens.bgHover : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            focusColor: AppTokens.accent.withValues(alpha: 0.2),
            hoverColor: AppTokens.bgHover.withValues(alpha: 0.65),
            onTap: onTap,
            child: SizedBox(
              height: 34,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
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

class _ToolBadge extends StatelessWidget {
  const _ToolBadge({
    required this.label,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            focusColor: AppTokens.accent.withValues(alpha: 0.2),
            onTap: onTap,
            child: SizedBox(
              height: 32,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
