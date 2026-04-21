import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

class AuthState {
  final Map<String, dynamic>? user;
  final bool isLoading;
  final String? error;

  AuthState({this.user, this.isLoading = false, this.error});

  AuthState copyWith({Map<String, dynamic>? user, bool? isLoading, String? error}) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    final access = await secureStorage.read(key: 'access');
    if (access != null) {
      try {
        final response = await dio.get('/auth/me');
        state = state.copyWith(user: response.data, isLoading: false);
      } catch (e) {
        state = state.copyWith(isLoading: false);
        await logout();
      }
    } else {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      
      final data = response.data;
      await secureStorage.write(key: 'access', value: data['access']);
      await secureStorage.write(key: 'refresh', value: data['refresh']);
      
      state = state.copyWith(user: data['user'], isLoading: false);
      return true;
    } catch (e: any) {
      state = state.copyWith(
        isLoading: false, 
        error: e.response?.data['error'] ?? 'Login failed'
      );
      return false;
    }
  }

  Future<bool> signup({
    required String email,
    required String password,
    required String fullName,
    required String idNumber,
    required String role,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await dio.post('/auth/signup', data: {
        'email': email,
        'password': password,
        'full_name': fullName,
        'id_number': idNumber,
        'role': role,
      });
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e: any) {
      state = state.copyWith(
        isLoading: false, 
        error: e.response?.data['error'] ?? 'Signup failed'
      );
      return false;
    }
  }

  Future<void> logout() async {
    await secureStorage.deleteAll();
    state = AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
