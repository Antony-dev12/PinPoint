import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/sessions/new_session_screen.dart';
import '../screens/attendance/mark_attendance_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/signup';
      
      if (authState.isLoading) return null;
      
      if (authState.user == null) {
        return isLoggingIn ? null : '/login';
      }

      if (isLoggingIn) return '/';

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
        routes: [
          GoRoute(
            path: 'sessions/new',
            builder: (context, state) => const NewSessionScreen(),
          ),
          GoRoute(
            path: 'attend/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              final title = state.uri.queryParameters['title'] ?? 'Class Session';
              return MarkAttendanceScreen(sessionId: id, sessionTitle: title);
            },
          ),
        ],
      ),
    ],
  );
});
