import 'dart:math';
import 'package:dio/dio.dart';

class BookingHall {
  final String id, name, address;
  const BookingHall({required this.id, required this.name, this.address = ''});
}

class BookingSlot {
  final int start, end;
  const BookingSlot(this.start, this.end);
}

String bookingDateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
String bookingTime(int minutes) =>
    '${(minutes ~/ 60 % 24).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
DateTime bookingNow() => DateTime.now().toUtc().add(const Duration(hours: 6));
String bookingRequestId() {
  final random = Random.secure();
  return List.generate(
      20,
      (_) => 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'[
          random.nextInt(62)]).join();
}

bool bookingTimeAvailable(
    DateTime date, int start, int end, List<BookingSlot> slots,
    {DateTime? now}) {
  if (start < 540 || end > 1440 || end - start < 30) return false;
  final current = now ?? bookingNow();
  final day = DateTime(date.year, date.month, date.day);
  final today = DateTime(current.year, current.month, current.day);
  if (day.isBefore(today)) return false;
  if (day == today &&
      start * 60 < current.hour * 3600 + current.minute * 60 + current.second) {
    return false;
  }
  return !slots.any((slot) => start < slot.end && end > slot.start);
}

class BookingConflict implements Exception {}

/// Uses the existing hall system's public guest workflow. This Dio instance
/// deliberately has no Jaidem JWT interceptor: booking is a separate Firebase project.
class HallBookingService {
  static const database = 'projects/jaidembooking/databases/(default)';
  final Dio _dio;
  HallBookingService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://firestore.googleapis.com/v1/$database/',
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 30),
            ));

  Future<List<BookingHall>> halls() async {
    final halls = <BookingHall>[];
    String? token;
    do {
      final response = await _dio.get('documents/halls', queryParameters: {
        'pageSize': 100,
        if (token != null) 'pageToken': token,
      });
      for (final doc in response.data['documents'] as List? ?? []) {
        final fields = doc['fields'] as Map;
        halls.add(BookingHall(
            id: (doc['name'] as String).split('/').last,
            name: fields['name']?['stringValue'] as String? ?? '',
            address: fields['address']?['stringValue'] as String? ?? ''));
      }
      token = response.data['nextPageToken'] as String?;
    } while (token != null && token.isNotEmpty);
    return halls;
  }

  Future<List<BookingSlot>> slots(String hallId, DateTime date) async {
    final response = await _dio
        .post('documents/halls/${Uri.encodeComponent(hallId)}:runQuery', data: {
      'structuredQuery': {
        'from': [
          {'collectionId': 'bookings'}
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'date'},
            'op': 'EQUAL',
            'value': {'stringValue': bookingDateKey(date)}
          }
        },
      },
    });
    final slots = <BookingSlot>[];
    for (final row in response.data as List) {
      final doc = row['document'];
      if (doc == null) continue;
      final fields = doc['fields'] as Map;
      int minutes(String field) {
        final value = fields[field] as Map;
        return num.parse('${value['integerValue'] ?? value['doubleValue']}')
            .toInt();
      }

      slots.add(BookingSlot(minutes('start'), minutes('end')));
    }
    return slots..sort((a, b) => a.start.compareTo(b.start));
  }

  Future<void> submit({
    required String requestId,
    required BookingHall hall,
    required DateTime date,
    required int start,
    required int end,
    required String name,
    required String email,
    required String purpose,
    String group = '',
  }) async {
    final occupied = await slots(hall.id, date);
    if (!bookingTimeAvailable(date, start, end, occupied)) {
      throw BookingConflict();
    }
    final values = <String, Object>{
      'hallId': hall.id,
      'hallName': hall.name,
      'userId': 'guest-$requestId',
      'userName': name.trim(),
      'userEmail': email.trim().toLowerCase(),
      'date':
          '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}',
      'dateKey': bookingDateKey(date),
      'timeStart': bookingTime(start),
      'timeEnd': bookingTime(end),
      'startMin': start,
      'endMin': end,
      'desc': purpose.trim(),
      'status': 'pending',
      'question': '',
      if (group.trim().isNotEmpty) 'userGroupNumber': group.trim(),
    };
    try {
      await _dio.post('documents:commit', data: {
        'writes': [
          {
            'update': {
              'name':
                  '$database/documents/halls/${hall.id}/bookingRequests/$requestId',
              'fields': values.map((key, value) => MapEntry(
                  key,
                  value is int
                      ? {'integerValue': '$value'}
                      : {'stringValue': value})),
            },
            'currentDocument': {'exists': false},
            'updateTransforms': [
              for (final field in ['createdAt', 'updatedAt'])
                {'fieldPath': field, 'setToServerValue': 'REQUEST_TIME'},
            ],
          }
        ],
      });
    } on DioException catch (error) {
      final data = error.response?.data;
      if (error.response?.statusCode == 409 &&
          data is Map &&
          data['error'] is Map &&
          data['error']['status'] == 'ALREADY_EXISTS') {
        return; // A retry after a lost response must not create a second request.
      }
      rethrow;
    }
  }
}
