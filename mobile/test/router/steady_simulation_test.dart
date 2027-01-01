import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/router/steady_simulation.dart';

void main() {
  group(SteadySimulation, () {
    test('follows the clock while frames are on time', () {
      final simulation = SteadySimulation(
        duration: const Duration(milliseconds: 100),
      );

      expect(simulation.x(0), equals(0));
      expect(simulation.x(0.02), moreOrLessEquals(0.2));
      expect(simulation.x(0.05), moreOrLessEquals(0.5));
      expect(simulation.isDone(0.05), isFalse);
    });

    test('slows down for a late frame, and still ends at one', () {
      final simulation = SteadySimulation(
        duration: const Duration(milliseconds: 100),
      );

      expect(simulation.x(1), moreOrLessEquals(1 / 3));
      expect(simulation.x(2), moreOrLessEquals(2 / 3));
      expect(simulation.isDone(2), isFalse);
      expect(simulation.x(3), moreOrLessEquals(1));
      expect(simulation.x(4), equals(1));
      expect(simulation.isDone(4), isTrue);
    });

    test('runs back from where it is, no slower for the shorter way', () {
      final simulation = SteadySimulation.back(
        duration: const Duration(milliseconds: 100),
        from: 0.5,
      );

      expect(simulation.x(0), equals(0.5));
      expect(simulation.dx(0), isNegative);
      expect(simulation.x(0.02), moreOrLessEquals(0.3));
      expect(simulation.isDone(0.02), isFalse);
      expect(simulation.x(0.05), equals(0));
      expect(simulation.isDone(0.05), isTrue);
    });
  });
}
