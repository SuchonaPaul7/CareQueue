import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// --- SHARED CORE CONFIGS ---
import '../patient_domain/dashboard_page.dart';
import 'supabase_config.dart';
import 'splash_screen.dart'; // ✅ Lives right next to this router file

// --- ADMIN THEME & NAVIGATION SKELETON ---
import '../admin_domain/core/theme.dart' as AdminTheme;
import '../admin_domain/shared/widgets/main_scaffold.dart';

// --- ADMIN SIDE SCREENS ---

import '../admin_domain/features/dashboard/dashboard_screen.dart';
import '../admin_domain/features/appointments/appointments_screen.dart';
import '../admin_domain/features/doctors/doctor_list_screen.dart';
import '../admin_domain/features/doctors/doctor_profile_screen.dart';
import '../admin_domain/features/doctors/add_doctor_screen.dart';
import '../admin_domain/features/schedule/schedule_screen.dart';
import '../admin_domain/features/reviews/reviews_screen.dart';
import '../admin_domain/features/settings/settings_screen.dart';
import '../admin_domain/features/chat/live_chat_screen.dart';

// --- PATIENT THEME & NAVIGATION SKELETON ---
import '../patient_domain/patient_theme.dart' as PatientTheme;
import '../patient_domain/home_tab_content.dart';

// --- PATIENT SIDE SCREENS ---
import '../patient_domain/login_page.dart';
import '../patient_domain/signup_page.dart';
import '../patient_domain/setting_page.dart';
import '../patient_domain/review_page.dart';
import '../patient_domain/patient_token_page.dart';
import '../patient_domain/patient_receipt_page.dart';
import '../patient_domain/book_slot_page.dart';
import '../patient_domain/payment_page.dart';
import '../patient_domain/appointment_history_page.dart';

// --- ROLE AUTH REDIRECT LOGIC CONTROLLER ---
bool get _isLoggedIn => SupabaseConfig.auth.currentSession != null;

String _getUserRole() {
  final user = SupabaseConfig.auth.currentUser;
  if (user == null) return '';
  return user.userMetadata?['role'] ?? 'patient';
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final onSplashPage = state.matchedLocation == '/';
    final onLoginPage  = state.matchedLocation == '/login';
    final onSignupPage = state.matchedLocation == '/signup';

    if (!_isLoggedIn) {
      if (!onSplashPage && !onLoginPage && !onSignupPage) return '/login'; //
      return null;
    }

    if (_isLoggedIn && (onLoginPage || onSplashPage || onSignupPage)) {
      final role = _getUserRole();
      if (role == 'admin') return '/admin';
      return '/patient';
    }

    if (_isLoggedIn) {
      final role = _getUserRole();
      if (role != 'admin' && state.matchedLocation.startsWith('/admin')) {
        return '/patient';
      }
      if (role == 'admin' && state.matchedLocation.startsWith('/patient')) {
        return '/admin';
      }
    }

    return null;
  },
  errorBuilder: (context, state) => Theme(
    data: AdminTheme.AppTheme.lightTheme,
    child: Scaffold(
      body: Center(
        child: Text('Page not found: ${state.error}', style: const TextStyle(color: Colors.red)),
      ),
    ),
  ),
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const SplashScreen(),
    ),

    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginPage(),
    ),

    GoRoute(
      path: '/signup',
      builder: (_, __) => const SignupPage(),
    ),


    ShellRoute(
      builder: (context, state, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AdminTheme.AppTheme.themeModeNotifier,
          builder: (context, currentMode, _) {
            final isDark = currentMode == ThemeMode.dark;
            return Theme(
              data: isDark ? AdminTheme.AppTheme.darkTheme : AdminTheme.AppTheme.lightTheme,
              child: MainScaffold(child: child),
            );
          },
        );
      },
      routes: [
        GoRoute(
          path: '/admin',
          builder: (_, __) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/admin/appointments',
          builder: (_, state) => AppointmentsScreen(
            isAdmin: true,
            initialStatus: state.uri.queryParameters['status'],
            initialDate: state.uri.queryParameters['date'],
          ),
        ),
        GoRoute(
          path: '/admin/reviews',
          builder: (_, __) => const ReviewsScreen(),
        ),
        GoRoute(
          path: '/admin/settings',
          builder: (_, __) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/admin/chat',
          builder: (_, __) => const LiveChatScreen(),
        ),
        GoRoute(
          path: '/admin/doctors',
          builder: (_, state) => DoctorListScreen(
            initialStatus: state.uri.queryParameters['status'],
          ),
          routes: [
            GoRoute(
              path: 'add',
              builder: (_, __) => const AddDoctorScreen(),
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => DoctorProfileScreen(doctorId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: ':id/edit',
              builder: (_, state) => AddDoctorScreen(doctorId: state.pathParameters['id']),
            ),
          ],
        ),
        GoRoute(
          path: '/admin/schedule',
          builder: (_, __) => const ScheduleScreen(),
          routes: [
            GoRoute(
              path: ':doctorId',
              builder: (_, state) => ScheduleScreen(doctorId: state.pathParameters['doctorId']),
            ),
          ],
        ),
      ],
    ),


    ShellRoute(
      builder: (context, state, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: PatientTheme.PatientTheme.themeNotifier,
          builder: (context, currentMode, _) {
            final isDark = currentMode == ThemeMode.dark;
            return Theme(
              data: ThemeData(
                primarySwatch: Colors.teal,
                primaryColor: Colors.teal,
                scaffoldBackgroundColor: isDark ? PatientTheme.PatientTheme.bgDark : PatientTheme.PatientTheme.bgLight,
                brightness: isDark ? Brightness.dark : Brightness.light,
                useMaterial3: true,
                appBarTheme: AppBarTheme(
                  backgroundColor: isDark ? const Color(0xFF13132A) : Colors.teal,
                  iconTheme: const IconThemeData(color: Colors.white),
                  titleTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              child: child,
            );
          },
        );
      },
      routes: [
        GoRoute(
          path: '/patient',
          builder: (_, __) => const DashboardPage(),
        ),

        GoRoute(
          path: '/patient/settings',
          builder: (_, state) {
            final data = state.extra as Map<String, dynamic>? ?? {};
            return SettingsPage(currentData: data);
          },
        ),
        GoRoute(
          path: '/patient/review',
          builder: (_, state) {
            final isDoctor = state.uri.queryParameters['isDoctor'] == 'true';
            final docId = state.uri.queryParameters['doctorId'];
            return ReviewPage(isDoctorReview: isDoctor, doctorId: docId);
          },
        ),
        GoRoute(
          path: '/patient/token',
          builder: (_, state) => PatientTokenPage(doctorId: state.uri.queryParameters['doctorId']),
        ),
        GoRoute(
          path: '/patient/receipt',
          builder: (_, __) => const PatientReceiptPage(),
        ),
        GoRoute(
          path: '/patient/history',
          builder: (_, __) => const AppointmentHistoryPage(),
        ),
        GoRoute(
          path: '/patient/book/:doctorId',
          builder: (_, state) {
            final docId = state.pathParameters['doctorId']!;
            final extras = state.extra as Map<String, dynamic>? ?? {};
            return BookSlotPage(
              doctorId: docId,
              doctorName: extras['doctorName'] ?? 'Unknown Doctor',
              fee: (extras['fee'] as num?)?.toDouble() ?? 0.0,
              scheduleId: extras['scheduleId'] ?? '',
            );
          },
        ),
        GoRoute(
          path: '/patient/payment',
          builder: (_, state) {
            final extras = state.extra as Map<String, dynamic>? ?? {};
            return PaymentPage(
              doctorId: extras['doctorId'] ?? '',
              doctorName: extras['doctorName'] ?? '',
              fee: (extras['fee'] as num?)?.toDouble() ?? 0.0,
              scheduleId: extras['scheduleId'] ?? '',
              selectedDate: extras['selectedDate'] ?? DateTime.now(),
              selectedSlotString: extras['selectedSlotString'] ?? '',
              slotId: extras['slotId'],
            );
          },
        ),
      ],
    ),
  ],
);
