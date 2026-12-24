import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/features/plan/forecast_screen.dart';

void main() {
  test('forecast rises every week and stays under the cap', () {
    final s = forecastScores(start: 61, daysPerWeek: 5, minutesPerDay: 15);
    expect(s.length, forecastWeeks + 1);
    expect(s.first, 61);
    for (var i = 1; i < s.length; i++) {
      expect(s[i], greaterThan(s[i - 1]));
    }
    expect(s.last, lessThanOrEqualTo(95));
  });

  test('more practice time forecasts a bigger gain, but not proportionally', () {
    double gain(int minutes) {
      final s = forecastScores(start: 40, daysPerWeek: 5, minutesPerDay: minutes);
      return s.last - s.first;
    }

    expect(gain(30), greaterThan(gain(15)));
    expect(gain(30), lessThan(gain(15) * 2));
  });

  test('without practice the score slides, and the level-up week is the first new level', () {
    final idle = idleScores(61);
    expect(idle.last, lessThan(idle.first));
    String band(double s) => s < 60 ? 'B1' : (s < 75 ? 'B2' : 'C1');
    expect(levelUpWeek([61, 70, 76, 80], band), 2);
    expect(levelUpWeek([61, 62, 63], band), isNull);
  });
}
