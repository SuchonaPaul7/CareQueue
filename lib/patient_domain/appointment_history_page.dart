import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'patient_theme.dart';
import 'payment_service.dart';

class AppointmentHistoryPage extends StatefulWidget {
  const AppointmentHistoryPage({super.key});

  @override
  State<AppointmentHistoryPage> createState() => _AppointmentHistoryPageState();
}

class _AppointmentHistoryPageState extends State<AppointmentHistoryPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final PaymentService _paymentService = PaymentService();

  List<Map<String, dynamic>> _myAppointments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAppointmentHistory();
  }

  Future<void> _loadAppointmentHistory() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }

      final appointmentsRes = await _supabase
          .from('appointments')
          .select('*, doctors(*, specialities(*)), time_slots(*)')
          .eq('patient_id', user.id)
          .order('created_at', ascending: false);

      List<Map<String, dynamic>> enrichedAppointments = [];
      for (var appt in appointmentsRes) {
        final doctorData = appt['doctors'] as Map<String, dynamic>?;
        final specialtyData = doctorData?['specialities'] as Map<String, dynamic>?;
        final slotData = appt['time_slots'] as Map<String, dynamic>?;

        final String realDoctorName = doctorData?['name']?.toString() ?? 'Unknown Doctor';

        String realSpecialty = 'General Medicine';
        if (specialtyData != null && specialtyData['name'] != null) {
          realSpecialty = specialtyData['name'].toString();
        } else if (doctorData != null && doctorData['dept'] != null) {
          realSpecialty = doctorData['dept'].toString();
        }

        final String rawSlotDate = slotData?['slot_date']?.toString() ?? 'N/A';
        final String rawStart = slotData?['start_time']?.toString() ?? '';
        final String rawEnd = slotData?['end_time']?.toString() ?? '';

        String formattedTimeRange = 'N/A';
        if (rawStart.isNotEmpty && rawEnd.isNotEmpty) {
          formattedTimeRange = '${rawStart.substring(0, 5)} - ${rawEnd.substring(0, 5)}';
        }

        enrichedAppointments.add({
          ...appt,
          'resolved_doctor_name': realDoctorName,
          'resolved_specialty': realSpecialty,
          'appointment_date': rawSlotDate,
          'appointment_time': formattedTimeRange,
        });
      }

      if (mounted) {
        setState(() {
          _myAppointments = enrichedAppointments;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading booking history: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cancelAppointment(String appointmentId) async {
    setState(() => _isLoading = true);
    final bool success = await _paymentService.requestRefund(appointmentId: appointmentId);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Appointment Cancelled & Refund Request Sent!'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadAppointmentHistory();
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to cancel appointment. Please try again.'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'serving':
      case 'active':
        return Colors.teal;
      case 'cancelled':
      case 'refunded':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: PatientTheme.buildStandardAppBar(context, 'My Appointments'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _myAppointments.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_month_outlined, size: 64, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text(
              'No appointments found.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _myAppointments.length,
        itemBuilder: (context, index) {
          final appt = _myAppointments[index];
          final status = appt['status']?.toString() ?? 'Pending';
          final String apptId = appt['id'].toString();

          final bool canCancel = status.toLowerCase() == 'pending' || status.toLowerCase() == 'confirmed';

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                  spreadRadius: 1,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.teal.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Token #${appt['serial_no'] ?? 'N/A'}',
                          style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: _getStatusColor(status),
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.teal.withOpacity(0.08),
                        radius: 22,
                        child: const Icon(Icons.person, color: Colors.teal, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appt['resolved_doctor_name'],
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isDark ? Colors.white : const Color(0xFF1E293B)),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              appt['resolved_specialty'],
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.grey.shade400 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, thickness: 0.8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Amount Paid', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            '৳${appt['amount_paid'] ?? 0}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.teal),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text('Appointment Date', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            appt['appointment_date'].toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Schedule Time', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          const SizedBox(height: 2),
                          Text(
                            appt['appointment_time'].toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isDark ? Colors.teal.shade300 : Colors.teal.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Divider(height: 20, thickness: 0.8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Booking Transaction logged on:',
                        style: TextStyle(fontSize: 10, color: isDark ? Colors.grey.shade500 : Colors.grey.shade600),
                      ),
                      Text(
                        appt['created_at'] != null
                            ? DateTime.parse(appt['created_at']).toLocal().toString().split(' ')[0]
                            : 'N/A',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.grey.shade400 : Colors.black54,
                        ),
                      ),
                    ],
                  ),

                  if (canCancel) ...[
                    const Divider(height: 24, thickness: 0.8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        icon: const Icon(Icons.cancel_outlined, color: Colors.red, size: 16),
                        label: const Text(
                          'Cancel Appointment & Request Refund',
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          backgroundColor: Colors.red.withOpacity(0.05),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: isDark ? PatientTheme.cardDark : Colors.white,
                              title: Text('Cancel Appointment?', style: TextStyle(color: isDark ? Colors.white : Colors.black)),
                              content: Text(
                                'Are you sure you want to cancel this slot? A refund request will be automatically forwarded to the hospital administration desk.',
                                style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                              ),
                              actions: [
                                TextButton(
                                  child: const Text('No, Keep It', style: TextStyle(color: Colors.teal)),
                                  onPressed: () => Navigator.pop(context),
                                ),
                                TextButton(
                                  child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _cancelAppointment(apptId);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}