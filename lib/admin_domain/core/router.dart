import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../patient_domain/login_page.dart';
import '../features/chat/live_chat_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/doctors/doctor_list_screen.dart';
import '../features/doctors/doctor_profile_screen.dart';
import '../features/doctors/add_doctor_screen.dart';
import '../features/schedule/schedule_screen.dart';
import '../features/reviews/reviews_screen.dart';
import '../features/settings/settings_screen.dart';
import '../shared/widgets/main_scaffold.dart';
import '../features/appointments/appointments_screen.dart';

bool get _isLoggedIn => Supabase.instance.client.auth.currentSession != null;

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final onLoginPage = state.matchedLocation == '/login';
    if (!_isLoggedIn && !onLoginPage) return '/login';
    if (_isLoggedIn && onLoginPage) return '/';
    return null;
  },
  errorBuilder: (context, state) => Scaffold(
    body: Center(child: Text('Page not found: ${state.error}')),
  ),
  routes: [
    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginPage(),
    ),
    ShellRoute(
      builder: (_, __, child) => MainScaffold(child: child),
      routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => const DashboardScreen()
        ),

        GoRoute(
          path: '/appointments',
          builder: (_, state) => AppointmentsScreen(
            isAdmin: true,
            initialStatus: state.uri.queryParameters['status'],
            initialDate: state.uri.queryParameters['date'],
          ),
        ),

        GoRoute(
          path: '/admin/appointments',
          builder: (_, state) => AppointmentsScreen(
            isAdmin: true,
            initialStatus: state.uri.queryParameters['status'],
          ),
        ),

        GoRoute(
          path: '/patient/appointments',
          builder: (_, state) => AppointmentsScreen(
            isAdmin: false,
            initialStatus: state.uri.queryParameters['status'],
          ),
        ),

        GoRoute(
            path: '/reviews',
            builder: (_, __) => const ReviewsScreen()
        ),

        GoRoute(
            path: '/settings',
            builder: (_, __) => const SettingsScreen()
        ),

        GoRoute(
            path: '/chat',
            builder: (_, __) => const LiveChatScreen()
        ),

        GoRoute(
          path: '/doctors',
          builder: (_, state) => DoctorListScreen(
            initialStatus: state.uri.queryParameters['status'],
          ),
          routes: [
            GoRoute(
                path: 'add',
                builder: (_, __) => const AddDoctorScreen()
            ),
            GoRoute(
                path: ':id',
                builder: (_, state) => DoctorProfileScreen(doctorId: state.pathParameters['id']!)
            ),
            GoRoute(
                path: ':id/edit',
                builder: (_, state) => AddDoctorScreen(doctorId: state.pathParameters['id'])
            ),
          ],
        ),

        GoRoute(
          path: '/schedule',
          builder: (_, __) => const ScheduleScreen(),
          routes: [
            GoRoute(
                path: ':doctorId',
                builder: (_, state) => ScheduleScreen(doctorId: state.pathParameters['doctorId'])
            ),
          ],
        ),
      ],
    ),
  ],
);