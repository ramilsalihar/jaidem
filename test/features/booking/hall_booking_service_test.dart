import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/features/booking/data/hall_booking_service.dart';

void main() {
  final date = DateTime(2030, 1, 2);
  final now = DateTime(2030, 1, 1, 10);
  test('allows adjacent reservations but rejects every form of overlap', () {
    const occupied = [BookingSlot(600, 660)];
    expect(bookingTimeAvailable(date, 570, 600, occupied, now: now), isTrue);
    expect(bookingTimeAvailable(date, 660, 690, occupied, now: now), isTrue);
    for (final range in [
      (570, 630),
      (630, 690),
      (600, 660),
      (540, 720),
      (610, 640)
    ]) {
      expect(bookingTimeAvailable(date, range.$1, range.$2, occupied, now: now),
          isFalse);
    }
  });
  test('enforces opening hours and minimum duration including midnight end',
      () {
    expect(bookingTimeAvailable(date, 540, 570, [], now: now), isTrue);
    expect(bookingTimeAvailable(date, 1410, 1440, [], now: now), isTrue);
    expect(bookingTimeAvailable(date, 530, 570, [], now: now), isFalse);
    expect(bookingTimeAvailable(date, 1410, 1450, [], now: now), isFalse);
    expect(bookingTimeAvailable(date, 600, 615, [], now: now), isFalse);
    expect(bookingTimeAvailable(date, 660, 600, [], now: now), isFalse);
    expect(bookingTime(1440), '00:00');
    expect(bookingDateKey(date), '2030-01-02');
  });
  test('rejects past dates and elapsed times on the selected day', () {
    final clock = DateTime(2030, 1, 2, 10, 15);
    expect(bookingTimeAvailable(DateTime(2030, 1, 1), 700, 730, [], now: clock),
        isFalse);
    expect(bookingTimeAvailable(date, 600, 660, [], now: clock), isFalse);
    expect(bookingTimeAvailable(date, 630, 660, [], now: clock), isTrue);
  });
}
