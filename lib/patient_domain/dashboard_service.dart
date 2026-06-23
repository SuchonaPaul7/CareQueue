import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class DashboardService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<bool> bookAppointment(String scheduleId, Map<String, dynamic> appointmentData) async {
    try {
      final String? selectedSlotId = appointmentData['slot_id']?.toString();

      if (selectedSlotId != null && selectedSlotId.isNotEmpty) {
        final allSlotsRes = await _supabase
            .from('time_slots')
            .select('id, start_time')
            .eq('schedule_id', scheduleId)
            .order('start_time', ascending: true);

        final List<dynamic> slotsList = allSlotsRes as List;

        int timePositionIndex = slotsList.indexWhere(
                (slot) => slot['id'].toString() == selectedSlotId
        );

        int calculatedTokenNo = (timePositionIndex != -1) ? (timePositionIndex + 1) : 1;

        appointmentData['serial_no'] = calculatedTokenNo;
      } else {
        final res = await _supabase
            .from('appointments')
            .select('serial_no')
            .eq('schedule_id', scheduleId)
            .order('serial_no', ascending: false)
            .limit(1)
            .maybeSingle();

        int currentMax = (res != null && res['serial_no'] != null) ? (res['serial_no'] as int) : 0;
        appointmentData['serial_no'] = currentMax + 1;
      }

      appointmentData['schedule_id'] = scheduleId;

      await _supabase.from('appointments').insert(appointmentData);
      return true;
    } catch (e) {
      debugPrint('Error booking appointment: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getSlotsForDate(String doctorId, String dateString) async {
    try {
      final scheduleRes = await _supabase
          .from('doctor_schedules')
          .select('id')
          .eq('doctor_id', doctorId);

      if (scheduleRes == null || (scheduleRes as List).isEmpty) {
        debugPrint("DEBUG: No schedules found for doctor: $doctorId");
        return [];
      }

      List<String> scheduleIds = (scheduleRes as List)
          .map((s) => s['id'].toString())
          .toList();

      final response = await _supabase
          .from('time_slots')
          .select('*')
          .inFilter('schedule_id', scheduleIds)
          .eq('slot_date', dateString)
          .order('start_time', ascending: true);

      debugPrint("DEBUG: Total slots found in DB for $dateString: ${(response as List).length}");

      final bookedAppointments = await _supabase
          .from('appointments')
          .select('slot_id, status, reservation_expires_at, time_slots!inner(slot_date)')
          .inFilter('schedule_id', scheduleIds)
          .eq('time_slots.slot_date', dateString)
          .or('status.eq.confirmed,status.eq.pending,status.eq.completed,status.eq.paid');

      final rawAppointments = bookedAppointments as List;
      final now = DateTime.now();
      final Set<String> validBookedIds = {};

      for (var appt in rawAppointments) {
        if (appt['slot_id'] == null) continue;

        final String slotId = appt['slot_id'].toString();
        final String status = appt['status']?.toString().toLowerCase().trim() ?? '';

        if (status == 'confirmed' || status == 'completed' || status == 'paid') {
          validBookedIds.add(slotId);
        } else if (status == 'pending') {
          if (appt['reservation_expires_at'] != null) {
            final expiry = DateTime.parse(appt['reservation_expires_at'].toString());
            if (now.isAfter(expiry)) {
              debugPrint("TIMED OUT: Pending slot $slotId reservation expired at $expiry. Releasing back to public pool.");
              continue;
            }
          }
          validBookedIds.add(slotId);
        }
      }

      debugPrint("DEBUG: Genuinely Locked Slot IDs for $dateString right now: $validBookedIds");
      List<Map<String, dynamic>> allSlots = List<Map<String, dynamic>>.from(response as List);

      var available = allSlots.where((slot) => !validBookedIds.contains(slot['id'].toString())).toList();
      debugPrint("DEBUG: Available slots after filtering out active/valid bookings: ${available.length}");

      return available;

    } catch (e) {
      debugPrint('CRITICAL ERROR inside getSlotsForDate: $e');
      return [];
    }
  }
  Future<List<Map<String, dynamic>>> getAvailableTimeSlots(String scheduleId) async {
    try {
      final response = await _supabase
          .from('time_slots')
          .select('*')
          .eq('schedule_id', scheduleId)
          .order('start_time', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) { return []; }
  }

  Future<List<Map<String, dynamic>>> getSpecialities() async {
    try {
      final response = await _supabase.from('specialities').select('*').order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) { return []; }
  }

  Future<List<Map<String, dynamic>>> getAllDoctors({String? specialityId}) async {
    try {
      var query = _supabase.from('doctors').select('*, specialities(name)');
      if (specialityId != null && specialityId.isNotEmpty) query = query.eq('speciality_id', specialityId);
      final response = await query.order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) { return []; }
  }

  Future<List<Map<String, dynamic>>> searchDoctors(String queryStr, {String? specialityId}) async {
    try {
      var query = _supabase.from('doctors').select('*, specialities(name)');

      if (specialityId != null && specialityId.isNotEmpty) {
        query = query.eq('speciality_id', specialityId);
      }

      final response = await query.order('name', ascending: true);
      List<Map<String, dynamic>> allDoctors = List<Map<String, dynamic>>.from(response);

      if (queryStr.trim().isNotEmpty) {
        final q = queryStr.trim().toLowerCase();

        allDoctors = allDoctors.where((doc) {
          final docName = (doc['name'] ?? '').toString().toLowerCase();
          final specName = (doc['specialities']?['name'] ?? '').toString().toLowerCase();

          return docName.contains(q) || specName.contains(q);
        }).toList();
      }

      return allDoctors;
    } catch (e) {
      debugPrint('Search error: $e');
      return [];
    }
  }  Future<Map<String, dynamic>?> getDoctorProfile(String doctorId) async {
    try {
      final response = await _supabase.from('doctors').select('*, specialities(name)').eq('id', doctorId).maybeSingle();
      return response;
    } catch (e) { return null; }
  }

  Stream<List<Map<String, dynamic>>> streamAppointmentUpdates(String appointmentId) {
    return _supabase.from('appointments').stream(primaryKey: ['id']).eq('id', appointmentId);
  }

  Stream<List<Map<String, dynamic>>> streamLiveQueue(String scheduleId) {
    return _supabase.from('doctor_schedules').stream(primaryKey: ['id']).eq('id', scheduleId);
  }

  Future<void> debugSlots(String doctorId) async {
    try {
      final scheduleRes = await _supabase
          .from('doctor_schedules')
          .select('id')
          .eq('doctor_id', doctorId);

      if (scheduleRes == null || (scheduleRes as List).isEmpty) {
        debugPrint("DEBUG: No schedules for this doctor!");
        return;
      }

      List<String> scheduleIds = (scheduleRes as List).map((s) => s['id'].toString()).toList();
      final allSlots = await _supabase
          .from('time_slots')
          .select('*')
          .inFilter('schedule_id', scheduleIds);

      debugPrint("DEBUG: Total slots in database for these schedules: ${(allSlots as List).length}");
    } catch (e) {
      debugPrint("DEBUG: Critical error in debugSlots: $e");
    }
  }
}