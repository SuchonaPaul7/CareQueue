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
  List<dynamic> _activeSchedules = [];
  bool _isLoading = true;
  double _calculatedAvgRating = 0.0;
  bool _canReview = false;

  static const _dayNames = ['Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  @override
  void initState() {
    super.initState();
    _loadDoctorProfileAndReviews();
    _checkReviewEligibility();
  }

  Future<void> _checkReviewEligibility() async {
    final eligible = await _reviewService.canPatientReview(doctorId: widget.doctorId);
    if (mounted) {
      setState(() {
        _canReview = eligible;
      });
    }
  }

  Future<void> _loadDoctorProfileAndReviews() async {
    try {
      setState(() => _isLoading = true);

      // 1. Fetch Doctor and Education
      final docData = await _supabase
          .from('doctors')
          .select('*, specialities(name), doctor_education(*)')
          .eq('id', widget.doctorId)
          .maybeSingle();

      // 2. Fetch Reviews
      final reviewData = await _reviewService.getDoctorReviews(widget.doctorId);

      // 3. EXPLICITLY Fetch Schedules
      final scheduleData = await _supabase
          .from('doctor_schedules')
          .select('*')
          .eq('doctor_id', widget.doctorId)
          .eq('is_active', true);

      double avgRating = 0.0;
      if (reviewData.isNotEmpty) {
        double total = 0;
        for (var r in reviewData) {
          total += (r['rating'] as num).toDouble();
        }
        avgRating = total / reviewData.length;
      }

      List<dynamic> schedules = List<dynamic>.from(scheduleData);
      schedules.sort((a, b) => (a['day_of_week'] as int).compareTo(b['day_of_week'] as int));

      if (mounted) {
        setState(() {
          _doctorData = docData;
          _doctorReviews = reviewData;
          _activeSchedules = schedules;
          _calculatedAvgRating = avgRating;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatActiveDaysFull(List<dynamic> schedules) {
    if (schedules.isEmpty) return 'No active schedule';
    final days = schedules.map((e) => e['day_of_week'] as int).toSet().toList()..sort();
    List<String> groups = [];
    int start = days.first;
    int end = days.first;

    for (int i = 1; i < days.length; i++) {
      if (days[i] == end + 1) {
        end = days[i];
      } else {
        if (start == end) {
          groups.add(_dayNames[start]);
        } else if (end == start + 1) {
          groups.add('${_dayNames[start]}, ${_dayNames[end]}');
        } else {
          groups.add('${_dayNames[start]} - ${_dayNames[end]}');
        }
        start = days[i];
        end = days[i];
      }
    }

    if (start == end) {
      groups.add(_dayNames[start]);
    } else if (end == start + 1) {
      groups.add('${_dayNames[start]}, ${_dayNames[end]}');
    } else {
      groups.add('${_dayNames[start]} - ${_dayNames[end]}');
    }

    return groups.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? const Color(0xFFA855F7) : Colors.teal;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
        body: Center(child: CircularProgressIndicator(color: activeColor)),
      );
    }

    if (_doctorData == null) {
      return Scaffold(
        backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
        body: const Center(child: Text('Doctor profile data unresolvable.')),
      );
    }

    final doctor = _doctorData!;
    final String name = doctor['name'] ?? 'Unknown';
    final String photoUrl = doctor['photo_url'] ?? '';
    final String speciality = doctor['specialities']?['name'] ?? 'General';
    final String status = doctor['status'] ?? 'inactive';
    final int exp = doctor['experience_years'] ?? 0;
    final double fee = (doctor['fee'] as num?)?.toDouble() ?? 0.0;
    final String bio = doctor['bio'] ?? 'No bio details provided.';
    final String phone = doctor['phone'] ?? 'Not provided';
    final String email = doctor['email'] ?? 'Not provided';
    final List<dynamic> education = doctor['doctor_education'] ?? [];

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,

      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
            color: isDark ? PatientTheme.cardDark : Colors.white,
            border: Border(top: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
            boxShadow: isDark ? [] : [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))
            ]
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.calendar_month_rounded, size: 20, color: Colors.white),
              label: const Text('Book Appointment', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: activeColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: () async {
                if (_activeSchedules.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No active schedules found for this doctor.")));
                  return;
                }

                final schedule = _activeSchedules[0];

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
            ),
          ),
        ),
      ),

      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: _activeSchedules.isNotEmpty ? 240 : 220,
            pinned: true,
            elevation: 0,
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.teal,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2D3748) : Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.teal,
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1),
                      width: 1.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? PatientTheme.cardDark : Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: CircleAvatar(
                              radius: 37,
                              backgroundColor: Colors.teal.shade100,
                              backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                              child: photoUrl.isEmpty ? Text(name[0], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)) : null,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, height: 1.2),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  speciality,
                                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 10),

                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: status == 'active' ? Colors.white : Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      color: status == 'active' ? Colors.teal.shade800 : Colors.red.shade700,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),

                                if (_activeSchedules.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.black.withOpacity(0.3) : Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Icon(Icons.calendar_today_rounded, size: 14, color: isDark ? const Color(0xFFA855F7) : Colors.white),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _formatActiveDaysFull(_activeSchedules),
                                            style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: _MetricGridItem(icon: Icons.workspace_premium_outlined, label: 'Experience', value: '$exp Yrs', isDark: isDark)),
                      const SizedBox(width: 16),
                      Expanded(child: _MetricGridItem(icon: null, isTaka: true, label: 'Consultation', value: fee.toStringAsFixed(0), isDark: isDark)),
                      const SizedBox(width: 16),
                      Expanded(child: _MetricGridItem(icon: Icons.star_outline_rounded, label: 'Avg Rating', value: _calculatedAvgRating > 0 ? _calculatedAvgRating.toStringAsFixed(1) : 'N/A', isDark: isDark, isRating: true)),
                    ],
                  ),
                  const SizedBox(height: 40),

                  const Text('Professional Biography', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Text(
                    bio,
                    style: TextStyle(height: 1.8, color: isDark ? Colors.grey.shade400 : Colors.grey.shade700),
                  ),
                  const SizedBox(height: 32),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300, width: 1.5),
                      boxShadow: isDark ? [] : [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Contact Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: activeColor.withOpacity(0.1), shape: BoxShape.circle),
                              child: Icon(Icons.phone_outlined, size: 18, color: activeColor),
                            ),
                            const SizedBox(width: 16),
                            Text(phone, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: activeColor.withOpacity(0.1), shape: BoxShape.circle),
                              child: Icon(Icons.email_outlined, size: 18, color: activeColor),
                            ),
                            const SizedBox(width: 16),
                            Expanded(child: Text(email, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  if (education.isNotEmpty) ...[
                    const Text('Education Background', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    ...education.map((edu) => _EducationTimelineTile(edu: edu, isDark: isDark)),
                    const SizedBox(height: 32),
                  ],

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Patient Reviews', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReviewPage(isDoctorReview: true, doctorId: widget.doctorId),
                            ),
                          ).then((_) {
                            _loadDoctorProfileAndReviews();
                          });
                        },
                        child: Text(
                          'Reviews',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: activeColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (_doctorReviews.isEmpty)
                    Text('No reviews posted for this doctor yet.', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontStyle: FontStyle.italic))
                  else
                    ..._doctorReviews.take(3).map((r) => _FeedbackItemCard(review: r, isDark: isDark)),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricGridItem extends StatelessWidget {
  final IconData? icon;
  final String label, value;
  final bool isDark, isRating, isTaka;

  const _MetricGridItem({
    this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.isRating = false,
    this.isTaka = false
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isDark ? const Color(0xFFA855F7) : Colors.teal;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
          color: isDark ? PatientTheme.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: isRating ? const Color(0xFFFFF7ED) : activeColor.withOpacity(0.08), shape: BoxShape.circle),
            child: isTaka
                ? Text('৳', style: TextStyle(fontSize: 20, color: activeColor, fontWeight: FontWeight.bold, height: 1.1))
                : Icon(icon, size: 20, color: isRating ? const Color(0xFFF59E0B) : activeColor),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white60 : Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _EducationTimelineTile extends StatelessWidget {
  final Map<String, dynamic> edu;
  final bool isDark;

  const _EducationTimelineTile({required this.edu, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final String degree = edu['degree'] ?? '';
    final String institution = edu['institution'] ?? 'Not specified';
    final int? year = edu['year'];
    final activeColor = isDark ? const Color(0xFFA855F7) : Colors.teal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 12, height: 12, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: activeColor.withOpacity(0.8), shape: BoxShape.circle)),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(degree, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('$institution${year != null ? '  •  Class of $year' : ''}', style: TextStyle(fontSize: 14, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackItemCard extends StatelessWidget {
  final Map<String, dynamic> review;
  final bool isDark;

  const _FeedbackItemCard({required this.review, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final double rating = (review['rating'] as num?)?.toDouble() ?? 5.0;
    final String comment = review['comment'] ?? '';
    final String patientName = review['patient_name'] ?? review['patients']?['name'] ?? 'Verified Patient';

    return Container(
      margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: isDark ? PatientTheme.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  return Icon(
                    index < rating ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 16,
                    color: const Color(0xFFF59E0B),
                  );
                }),
              ),
              const SizedBox(width: 6),
              Text(rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              Text(patientName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300)
              ),
              child: Text('"$comment"', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, height: 1.5)),
            ),
          ],
        ],
      ),
    );
  }
}