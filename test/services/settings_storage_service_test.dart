import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:gifikindyr/data/services/settings_storage_service.dart';
import 'package:gifikindyr/domain/models/steam_preset.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';

void main() {
  test('SettingsStorageService saves and loads preferences JSON', () async {
    final tempDir = await Directory.systemTemp.createTemp('gifikindyr_prefs_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final filePath = p.join(tempDir.path, 'preferences.json');
    final storage = SettingsStorageService(
      filePathProvider: () async => filePath,
    );

    final empty = await storage.load();
    expect(empty.preset, SteamPreset.artworkMain);

    const prefs = AppPreferences(
      outputDir: '/tmp/gifs',
      preset: SteamPreset.socialHd,
      sizeTarget: SizeTarget.social10Mb,
      fps: 24,
      customWidth: 720,
      applySteamPatch: false,
      browserCookies: 'chrome',
      toolOverrides: {ExternalTool.ytDlp: '/custom/yt-dlp'},
    );
    await storage.save(prefs);

    final loaded = await storage.load();
    expect(loaded.outputDir, '/tmp/gifs');
    expect(loaded.preset, SteamPreset.socialHd);
    expect(loaded.sizeTarget, SizeTarget.social10Mb);
    expect(loaded.fps, 24);
    expect(loaded.customWidth, 720);
    expect(loaded.applySteamPatch, isFalse);
    expect(loaded.browserCookies, 'chrome');
    expect(loaded.toolOverrides[ExternalTool.ytDlp], '/custom/yt-dlp');
  });
}
