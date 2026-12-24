import 'package:flutter_test/flutter_test.dart';
import 'package:learnerd/features/welcome/name_screen.dart';

void main() {
  test('Sora greets by name for the time of day', () {
    expect(greetingFor('Rafi', DateTime(2026, 12, 23, 9)), "Hello Rafi, good morning! It's a pleasure to meet you.");
    expect(greetingFor('Rafi', DateTime(2026, 12, 23, 14)), "Hello Rafi, good afternoon! It's a pleasure to meet you.");
    expect(greetingFor('Rafi', DateTime(2026, 12, 23, 20)), "Hello Rafi, good evening! It's a pleasure to meet you.");
    expect(partOfDay(DateTime(2026, 12, 23, 0, 10)), 'evening');
    expect(partOfDay(DateTime(2026, 12, 23, 5)), 'morning');
  });
}
