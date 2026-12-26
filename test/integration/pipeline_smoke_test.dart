@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:gifikindyr/data/services/ffmpeg_service.dart';
import 'package:gifikindyr/data/services/gif_patcher_service.dart';
import 'package:gifikindyr/data/services/process_runner_service.dart';
import 'package:gifikindyr/data/services/tool_locator_service.dart';
import 'package:gifikindyr/domain/models/steam_preset.dart';
import 'package:gifikindyr/domain/models/tool_status.dart';

void main() {
  test('encodes synthetic MP4 to <= 5 MB Steam GIF89a with ffmpeg', () async {
    const runner = SystemProcessRunner();
    final locator = ToolLocatorService(processRunner: runner);
    final ffmpegStatus = await locator.locate(
      ExternalTool.ffmpeg,
      fetchVersion: false,
    );
    expect(ffmpegStatus.isFound, isTrue, reason: 'ffmpeg must be installed');
    final ffmpeg = ffmpegStatus.executablePath!;

    final tempDir = await Directory.systemTemp.createTemp('steam_gif_smoke_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final sampleMp4 = p.join(tempDir.path, 'sample.mp4');
    final outGif = p.join(tempDir.path, 'sample.gif');

    // Generate a 2-second synthetic test video (no network needed).
    final gen = await runner.run(ffmpeg, [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc=duration=2:size=640x360:rate=25',
      '-c:v',
      'libx264',
      '-pix_fmt',
      'yuv420p',
      sampleMp4,
    ]);
    expect(gen.exitCode, 0, reason: gen.stderr);

    const ffmpegService = FfmpegService();
    final args = ffmpegService.buildGifArgs(
      inputPath: sampleMp4,
      outputPath: outGif,
      width: SteamPreset.artworkMain.width,
      fps: 15,
    );
    final enc = await runner.run(ffmpeg, args);
    expect(enc.exitCode, 0, reason: enc.stderr);

    final bytes = await File(outGif).readAsBytes();
    expect(bytes.length, lessThanOrEqualTo(SteamPreset.maxSteamBytes));
    // Verify GIF89a magic header.
    expect(String.fromCharCodes(bytes.sublist(0, 6)), 'GIF89a');

    // Verify optional Steam trailing byte patch.
    const patcher = GifPatcherService();
    final patched = await patcher.patchFile(outGif);
    expect(patched, isTrue);
    final patchedBytes = await File(outGif).readAsBytes();
    expect(patchedBytes.last, GifPatcherService.steamPatchedTrailer);
  });
}
