import '../../../../core/supabase_config.dart';

class PaymentService {
  final _client = SupabaseConfig.client;

  Future<Map<String, dynamic>?> bookAppointment(Map<String, dynamic> appointmentData) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;

      final doctorId = appointmentData['doctor_id'];
      final slotId = appointmentData['slot_id'];
      final slotRes = await _client
          .from('time_slots')
          .select('slot_date')
          .eq('id', slotId)
          .single();

      final slotDate = slotRes['slot_date'];
      final res = await _client
          .from('appointments')
          .select('serial_no, time_slots!inner(slot_date)')
          .eq('doctor_id', doctorId)
          .eq('time_slots.slot_date', slotDate)
          .order('serial_no', ascending: false)
          .limit(1)
          .maybeSingle();

      int currentMax = (res != null && res['serial_no'] != null) ? (res['serial_no'] as int) : 0;
      int nextSerialNo = currentMax + 1;
      appointmentData['serial_no'] = nextSerialNo;

      final data = await _client
          .from('appointments')
          .insert(appointmentData)
          .select()
          .single();

      return data;
    } catch (e) {
      print('Booking error: $e');
      return null;
    }
  }

  Future<bool> requestRefund({required String appointmentId}) async {
    try {
      await _client.from('appointments').update({
        'status': 'cancelled',
        'payment_status': 'refund_requested',
      }).eq('id', appointmentId);

      return true;
    } catch (e) {
      print('Refund request error: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getPatientBookingHistory() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final data = await _client
          .from('appointments')
          .select('*, doctor_schedules(*), time_slots(*)')
          .eq('patient_id', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Booking history fetch error: $e');
      return [];
    }
  }
}