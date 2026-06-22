import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<bool> registerPatient({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String address,
    required int age,
    required String gender,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'role': 'patient', 'name': fullName},
      );

      final user = response.user;
      if (user == null) return false;

      await _supabase.from('patients').insert({
        'id': user.id,
        'name': fullName,
        'phone': phone,
        'email': email,
        'address': address,
        'age': age,
        'gender': gender,
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> loginPatient({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response.user != null;
    } catch (e) {
      return false;
    }
  }
}