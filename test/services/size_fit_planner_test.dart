import 'package:flutter_test/flutter_test.dart';
import 'package:gifikindyr/data/services/size_fit_planner.dart';

void main() {
  const planner = SizeFitPlanner();

  test('SizeFitPlanner lowers FPS first then width progressively', () {
    final attempts = planner.buildAttempts(currentWidth: 506, currentFps: 18);
    expect(attempts, isNotEmpty);
    expect(attempts[0], (width: 506, fps: 15));
    expect(attempts[1], (width: 506, fps: 12));
    expect(attempts[2], (width: 506, fps: 10));
    expect(attempts[3].fps, 10);
    expect(attempts[3].width, lessThan(506));
  });

  test('SizeFitPlanner respects minimum floor bounds', () {
    final attempts = planner.buildAttempts(
      currentWidth: 200,
      currentFps: 10,
      minWidth: 200,
      minFps: 10,
    );
    expect(attempts, isEmpty);
  });
}
