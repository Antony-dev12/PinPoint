import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final sessionsProvider = FutureProvider<List<dynamic>>((ref) async {
  final response = await dio.get('/sessions');
  return response.data as List<dynamic>;
});

class SessionNotifier extends StateNotifier<AsyncValue<void>> {
  SessionNotifier() : super(const AsyncValue.data(null));

  Future<bool> createSession({
    required String courseCode,
    required String title,
    required double lat,
    required double lng,
    required int radius,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    state = const AsyncValue.loading();
    try {
      await dio.post('/sessions', data: {
        'course_code': courseCode,
        'title': title,
        'latitude': lat,
        'longitude': lng,
        'radius_meters': radius,
        'starts_at': startsAt.toIso8601String(),
        'ends_at': endsAt.toIso8601String(),
      });
      state = const AsyncValue.data(null);
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

final sessionActionProvider = StateNotifierProvider<SessionNotifier, AsyncValue<void>>((ref) {
  return SessionNotifier();
});
