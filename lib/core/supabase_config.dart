import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://suovckkvfzrmxogqjfpl.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN1b3Zja2t2ZnpybXhvZ3FqZnBsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkxOTk2NDksImV4cCI6MjA5NDc3NTY0OX0.4igJ-J1H5PJsTMw1yPYnXJD4DDWlwU6s3xxlswroT0Y';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => Supabase.instance.client.auth;
}

class Tables {
  static const admins = 'admins';
  static const doctors = 'doctors';
  static const doctorEducation = 'doctor_education';

  static const doctorSchedules = 'doctor_schedules';

  static const timeSlots = 'time_slots';
  static const appointments = 'appointments';
  static const reviews = 'reviews';
  static const specialities = 'specialities';

  static const users = 'users';
  static const patients = 'patients';
  static const payments = 'payments';
  static const liveChat = 'live_chat';
  static const systemConfig = 'system_config';
}

class Buckets {
  static const doctorPhotos = 'avatars';
  static const avatars = 'avatars';
}