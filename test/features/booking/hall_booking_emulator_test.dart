import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/features/booking/data/hall_booking_service.dart';

// Run against the existing booking project's Firestore rules in a local emulator.
// This test never uses production endpoints.
void main() {
  const host = String.fromEnvironment('BOOKING_EMULATOR_URL');
  test(
      'guest request follows existing rules, stays pending and reaches the admin',
      () async {
    final uri = Uri.parse(host);
    expect(uri.scheme, 'http');
    expect(['localhost', '127.0.0.1'], contains(uri.host));
    final base = '$host/v1/${HallBookingService.database}/';
    final admin = Dio(
        BaseOptions(baseUrl: base, headers: {'Authorization': 'Bearer owner'}));
    final guest = Dio(BaseOptions(baseUrl: base));
    final service = HallBookingService(dio: guest);
    final id = 'test-${bookingRequestId()}';
    final now = bookingNow();
    final date = DateTime(now.year, now.month, now.day + 2);
    await admin.patch('documents/halls/$id', data: {
      'fields': {
        'name': {'stringValue': 'Test hall'},
        'address': {'stringValue': 'Bishkek'},
      }
    });
    await admin.patch('documents/halls/$id/bookings/occupied', data: {
      'fields': {
        'hallId': {'stringValue': id},
        'date': {'stringValue': bookingDateKey(date)},
        'start': {'integerValue': '600'},
        'end': {'integerValue': '660'},
      }
    });
    final halls = await service.halls();
    final hall = halls.firstWhere((h) => h.id == id);
    final slots = await service.slots(id, date);
    expect(slots.single.start, 600);
    expect(slots.single.end, 660);
    await expectLater(
        service.submit(
            requestId: bookingRequestId(),
            hall: hall,
            date: date,
            start: 630,
            end: 690,
            name: 'Test User',
            email: 'test@example.com',
            purpose: 'Meeting'),
        throwsA(isA<BookingConflict>()));
    final requestId = bookingRequestId();
    await service.submit(
        requestId: requestId,
        hall: hall,
        date: date,
        start: 660,
        end: 1440,
        name: 'Test User',
        email: 'TEST@example.com',
        purpose: 'Meeting',
        group: '1.0');
    final response =
        await admin.get('documents/halls/$id/bookingRequests/$requestId');
    final fields = response.data['fields'];
    expect(fields['status']['stringValue'], 'pending');
    expect(fields['userEmail']['stringValue'], 'test@example.com');
    expect(fields['userGroupNumber']['stringValue'], '1.0');
    expect(fields['timeEnd']['stringValue'], '00:00');
    expect(fields['endMin']['integerValue'], '1440');
    expect(fields['createdAt']['timestampValue'], isNotNull);
    await service.submit(
        requestId: requestId,
        hall: hall,
        date: date,
        start: 660,
        end: 1440,
        name: 'Test User',
        email: 'test@example.com',
        purpose: 'Meeting',
        group: '1.0');
    final requests = await admin.get('documents/halls/$id/bookingRequests');
    expect(requests.data['documents'], hasLength(1));
    expect((await service.slots(id, date)).length,
        1); // Pending requests do not reserve the hall.
    await expectLater(
        guest.get('documents/halls/$id/bookingRequests/$requestId'),
        throwsA(isA<DioException>()));
  }, skip: host.isEmpty ? 'Requires a local Firestore emulator' : false);
}
