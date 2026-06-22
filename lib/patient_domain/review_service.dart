import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/supabase_config.dart';

class ReviewService {
  final SupabaseClient _client = SupabaseConfig.client;

  Future<bool> canPatientReview({String? doctorId}) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return false;
      var query = _client.from('appointments').select('id').eq('patient_id', userId).eq('status', 'completed');
      if (doctorId != null) {
        query = query.eq('doctor_id', doctorId);
      }

      final res = await query.limit(1);
      return res.isNotEmpty;
    } catch (e) {
      print('Eligibility check error: $e');
      return false;
    }
  }

  Future<bool> submitReview({
    String? doctorId,
    required double rating,
    required String comment,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return false;

      final patientData = await _client
          .from('patients')
          .select('name')
          .eq('id', userId)
          .maybeSingle();

      final String verifiedName = patientData?['name']?.toString() ?? 'Verified User';

      await _client.from('reviews').insert({
        'patient_id': userId,
        'patient_name': verifiedName,
        'doctor_id': doctorId,
        'rating': rating,
        'comment': comment,
      });
      return true;
    } catch (e) {
      print('Error submitting review: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getAllHospitalReviews() async {
    try {
      final data = await _client
          .from('reviews')
          .select('*, patients(name)')
          .filter('doctor_id', 'is', null)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Error fetching hospital reviews: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getDoctorReviews(String doctorId) async {
    try {
      final data = await _client
          .from('reviews')
          .select('*, patients(name)')
          .eq('doctor_id', doctorId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Error fetching doctor reviews: $e');
      return [];
    }
  }
}