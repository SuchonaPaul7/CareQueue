import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_service.dart';
import 'patient_theme.dart';
import 'book_slot_page.dart';
import 'review_service.dart';
import 'review_page.dart';

class PatientDoctorProfileScreen extends StatefulWidget {
  final String doctorId;
  const PatientDoctorProfileScreen({super.key, required this.doctorId});

  @override
  State<PatientDoctorProfileScreen> createState() => _PatientDoctorProfileScreenState();
}

class _PatientDoctorProfileScreenState extends State<PatientDoctorProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ReviewService _reviewService = ReviewService();

  Map<String, dynamic>? _doctorData;
  List<Map<String, dynamic>> _doctorReviews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorProfileAndReviews();
  }

  Future<void> _loadDoctorProfileAndReviews() async {
    try {
      setState(() => _isLoading = true);

      final docData = await _supabase
          .from('doctors')
          .select('*, specialities(name), doctor_education(*), doctor_schedules(*)')
          .eq('id', widget.doctorId)
          .maybeSingle();

      final reviewData = await _reviewService.getDoctorReviews(widget.doctorId);

      if (mounted) {
        setState(() {
          _doctorData = docData;
          _doctorReviews = reviewData;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('$e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
        body: const Center(child: CircularProgressIndicator(color: Colors.teal)),
      );
    }

    final String name = _doctorData?['name'] ?? 'Dr. Specialist';
    final String speciality = _doctorData?['specialities']?['name'] ?? 'General Consultation';
    final String experience = _doctorData?['experience_years']?.toString() ?? '10';
    final double fee = (_doctorData?['fee'] as num?)?.toDouble() ?? 500.0;
    final String bio = _doctorData?['bio'] ?? 'No biography available.';
    final List<dynamic> education = _doctorData?['doctor_education'] ?? [];
    final List<dynamic> schedules = _doctorData?['doctor_schedules'] ?? [];

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? PatientTheme.cardDark : Colors.teal,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Doctor Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.teal.withOpacity(0.1),
                        child: Text(
                          name.replaceAll('Dr. ', '').replaceAll('Prof. ', '').substring(0, 2).toUpperCase(),
                          style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                            const SizedBox(height: 4),
                            Text('$speciality Specialist', style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                              child: const Text('Available', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _buildMetricChip('$experience Yrs', 'Experience', Icons.workspace_premium_rounded, isDark),
                      const SizedBox(width: 10),
                      _buildMetricChip('৳${fee.toStringAsFixed(0)}', 'Fee', Icons.payments_outlined, isDark),
                      const SizedBox(width: 10),
                      _buildMetricChip('4.8 ★', 'Rating', Icons.star_border_purple500_rounded, isDark),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text('About', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                  const SizedBox(height: 8),
                  Text(bio, style: TextStyle(fontSize: 12, height: 1.5, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700)),
                  const SizedBox(height: 24),
                  Text('Education', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                  const SizedBox(height: 12),
                  ...education.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(padding: EdgeInsets.only(top: 4.0), child: Icon(Icons.circle, size: 6, color: Colors.teal)),
                        const SizedBox(width: 12),
                        Expanded(child: Text('${item['degree']} - ${item['institution']}', style: TextStyle(fontSize: 12, height: 1.4, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700))),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: isDark ? PatientTheme.cardDark : Colors.white, border: Border(top: BorderSide(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)))),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                  onPressed: () async {
                    if (schedules.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No active schedules found for this doctor.")));
                      return;
                    }

                    final schedule = schedules[0];

                    final bool? shouldRefresh = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookSlotPage(
                          doctorId: widget.doctorId,
                          doctorName: name,
                          fee: fee,
                          scheduleId: schedule['id'].toString(),
                        ),
                      ),
                    );
                    if (shouldRefresh == true && mounted) {
                      _loadDoctorProfileAndReviews();
                    }
                  },
                  child: const Text('Book Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip(String value, String label, IconData icon, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: isDark ? PatientTheme.cardDark : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0))),
        child: Column(
          children: [
            Icon(icon, color: Colors.teal, size: 18),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}