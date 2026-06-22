import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'patient_model.dart';

class ProfileService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<PatientProfile?> getProfileData() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final response = await _supabase
          .from('patients')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final Map<String, dynamic> profileData = response ?? {};

      if (!profileData.containsKey('email') || profileData['email'] == null) {
        profileData['email'] = user.email;
      }

      return PatientProfile.fromMap(profileData);
    } catch (e) {
      return null;
    }
  }

  Future<bool> updateProfileData(Map<String, dynamic> updatedData) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      await _supabase
          .from('patients')
          .upsert({
        'id': user.id,
        ...updatedData,
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<String?> uploadProfilePicture(File imageFile) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final String filePath = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await _supabase.storage
          .from('avatars')
          .upload(
        filePath,
        imageFile,
        fileOptions: const FileOptions(upsert: true),
      );

      final String publicUrl = _supabase.storage.from('avatars').getPublicUrl(filePath);

      await updateProfileData({'avatar_url': publicUrl});

      return publicUrl;
    } catch (e) {
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _supabase.auth.signOut();
    } catch (_) {}
  }
}