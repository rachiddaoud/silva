// Unit tests for core models. These run without a Flutter binding or Firebase,
// so they're safe in CI. Widget/integration tests that need Firebase should be
// added separately with proper mocks.

import 'package:flutter_test/flutter_test.dart';
import 'package:silva/models/victory_card.dart';

void main() {
  group('VictoryCard', () {
    const card = VictoryCard(
      id: 1,
      text: 'Drink water',
      imagePath: 'assets/doodles/drink.png',
    );

    test('defaults to not accomplished with no timestamp', () {
      expect(card.isAccomplished, isFalse);
      expect(card.timestamp, isNull);
    });

    test('copyWith can mark a victory accomplished', () {
      final now = DateTime(2026, 1, 1, 12);
      final done = card.copyWith(isAccomplished: true, timestamp: now);

      expect(done.isAccomplished, isTrue);
      expect(done.timestamp, now);
      // Original stays immutable.
      expect(card.isAccomplished, isFalse);
    });

    test('copyWith clearTimestamp removes the timestamp when un-checking', () {
      final done = card.copyWith(
        isAccomplished: true,
        timestamp: DateTime(2026, 1, 1),
      );
      final undone = done.copyWith(
        isAccomplished: false,
        clearTimestamp: true,
      );

      expect(undone.isAccomplished, isFalse);
      expect(undone.timestamp, isNull);
    });

    test('round-trips through JSON', () {
      final done = card.copyWith(
        isAccomplished: true,
        timestamp: DateTime(2026, 1, 1, 8, 30),
      );
      final restored = VictoryCard.fromJson(done.toJson());

      expect(restored, equals(done));
    });
  });
}
