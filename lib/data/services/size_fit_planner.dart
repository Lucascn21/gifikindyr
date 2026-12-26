/// Plans progressive FPS and width reductions to fit a GIF under a target byte limit.
final class SizeFitPlanner {
  const SizeFitPlanner();

  /// Returns a sequence of `(width, fps)` attempts smaller than the starting pair.
  List<({int width, int fps})> buildAttempts({
    required int currentWidth,
    required int currentFps,
    int minWidth = 200,
    int minFps = 10,
  }) {
    final attempts = <({int width, int fps})>[];
    var fps = currentFps;
    var width = currentWidth;

    while (attempts.length < 6) {
      if (fps > minFps) {
        fps = (fps - 3).clamp(minFps, currentFps);
      } else if (width > minWidth) {
        width = ((width * 0.85).round()).clamp(minWidth, currentWidth);
      } else {
        break;
      }
      final candidate = (width: width, fps: fps);
      if (attempts.isEmpty || attempts.last != candidate) {
        attempts.add(candidate);
      }
    }
    return attempts;
  }
}
