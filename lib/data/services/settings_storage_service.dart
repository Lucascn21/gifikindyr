import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/steam_preset.dart';
import '../../domain/models/tool_status.dart';

/// Immutable persisted user preferences for Gifikindyr.
final class AppPreferences {
  const AppPreferences({
    this.outputDir,
    this.preset = SteamPreset.artworkMain,
    this.sizeTarget = SizeTarget.steam5Mb,
    this.fps = 18,
    this.customWidth = 506,
    this.applySteamPatch = true,
    this.browserCookies = '',
    this.toolOverrides = const {},
  });

  final String? outputDir;
  final SteamPreset preset;
  final SizeTarget sizeTarget;
  final int fps;
  final int customWidth;
  final bool applySteamPatch;
  final String browserCookies;
  final Map<ExternalTool, String> toolOverrides;

  AppPreferences copyWith({
    String? outputDir,
    SteamPreset? preset,
    SizeTarget? sizeTarget,
    int? fps,
    int? customWidth,
    bool? applySteamPatch,
    String? browserCookies,
    Map<ExternalTool, String>? toolOverrides,
  }) {
    return AppPreferences(
      outputDir: outputDir ?? this.outputDir,
      preset: preset ?? this.preset,
      sizeTarget: sizeTarget ?? this.sizeTarget,
      fps: fps ?? this.fps,
      customWidth: customWidth ?? this.customWidth,
      applySteamPatch: applySteamPatch ?? this.applySteamPatch,
      browserCookies: browserCookies ?? this.browserCookies,
      toolOverrides: toolOverrides ?? this.toolOverrides,
    );
  }

  Map<String, Object?> toJson() => {
    'outputDir': outputDir,
    'preset': preset.name,
    'sizeTarget': sizeTarget.name,
    'fps': fps,
    'customWidth': customWidth,
    'applySteamPatch': applySteamPatch,
    'browserCookies': browserCookies,
    'toolOverrides': {
      for (final entry in toolOverrides.entries) entry.key.name: entry.value,
    },
  };

  factory AppPreferences.fromJson(Map<String, Object?> json) {
    final presetName = json['preset'] as String?;
    final targetName = json['sizeTarget'] as String?;
    final rawOverrides = json['toolOverrides'];
    final overrides = <ExternalTool, String>{};
    if (rawOverrides is Map) {
      for (final entry in rawOverrides.entries) {
        final key = '${entry.key}';
        final val = entry.value;
        if (val is String && val.trim().isNotEmpty) {
          for (final tool in ExternalTool.values) {
            if (tool.name == key) {
              overrides[tool] = val.trim();
            }
          }
        }
      }
    }

    const allowedBrowsers = {'', 'chrome', 'edge', 'firefox', 'brave'};
    final rawCookies = (json['browserCookies'] as String? ?? '').trim();
    final safeCookies = allowedBrowsers.contains(rawCookies) ? rawCookies : '';

    return AppPreferences(
      outputDir: json['outputDir'] as String?,
      preset: SteamPreset.values.firstWhere(
        (v) => v.name == presetName,
        orElse: () => SteamPreset.artworkMain,
      ),
      sizeTarget: SizeTarget.values.firstWhere(
        (v) => v.name == targetName,
        orElse: () => SizeTarget.steam5Mb,
      ),
      fps: (json['fps'] as int? ?? 18).clamp(10, 30),
      customWidth: (json['customWidth'] as int? ?? 506).clamp(64, 1920),
      applySteamPatch: json['applySteamPatch'] as bool? ?? true,
      browserCookies: safeCookies,
      toolOverrides: overrides,
    );
  }
}

/// Persists [AppPreferences] as JSON inside the OS application-support directory.
class SettingsStorageService {
  SettingsStorageService({Future<String> Function()? filePathProvider})
    : _filePathProvider = filePathProvider ?? _defaultFilePath;

  final Future<String> Function() _filePathProvider;

  Future<AppPreferences> load() async {
    try {
      final path = await _filePathProvider();
      final file = File(path);
      if (!await file.exists()) return const AppPreferences();
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return AppPreferences.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppPreferences.fromJson(
          decoded.map((k, v) => MapEntry('$k', v)),
        );
      }
      return const AppPreferences();
    } catch (_) {
      return const AppPreferences();
    }
  }

  Future<void> save(AppPreferences prefs) async {
    try {
      final path = await _filePathProvider();
      final file = File(path);
      await file.parent.create(recursive: true);
      final tmpFile = File('$path.tmp');
      await tmpFile.writeAsString(jsonEncode(prefs.toJson()), flush: true);
      await tmpFile.rename(path);
    } catch (_) {
      // Best-effort persistence.
    }
  }

  static Future<String> _defaultFilePath() async {
    final dir = await getApplicationSupportDirectory();
    return p.join(dir.path, 'preferences.json');
  }
}
