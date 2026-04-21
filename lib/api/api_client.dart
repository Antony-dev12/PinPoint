import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const secureStorage = FlutterSecureStorage();

final dio = Dio(BaseOptions(
  baseUrl: 'https://attendance-api.onrender.com', // Replace with your actual Render URL
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 15),
));

void setupInterceptors() {
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await secureStorage.read(key: 'access');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
    onError: (e, handler) async {
      if (e.response?.statusCode == 401) {
        final refresh = await secureStorage.read(key: 'refresh');
        if (refresh != null) {
          try {
            final response = await Dio().post(
              '${dio.options.baseUrl}/auth/refresh',
              data: {'refresh': refresh},
            );
            final newAccess = response.data['access'];
            await secureStorage.write(key: 'access', value: newAccess);
            
            // Retry the original request
            e.requestOptions.headers['Authorization'] = 'Bearer $newAccess';
            final clone = await dio.fetch(e.requestOptions);
            return handler.resolve(clone);
          } catch (err) {
            // Refresh failed, logout
            await secureStorage.deleteAll();
          }
        }
      }
      return handler.next(e);
    },
  ));
}
