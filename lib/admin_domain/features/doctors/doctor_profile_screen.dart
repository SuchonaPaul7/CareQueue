import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';

class DoctorProfileScreen extends StatefulWidget {
  final String doctorId;
  final bool isAdmin;

  const DoctorProfileScreen({
    super.key,
    required this.doctorId,
    this.isAdmin = true,
  });

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  Doctor? _doctor;
  List<Review> _reviews = [];
  List<DoctorSchedule> _activeSchedules = [];
  bool _loading = true;
  double _calculatedAvgRating = 0.0;

  static const _dayNames = ['Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  static const _shortDayNames = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final db = SupabaseConfig.client;

      final doctorRes = await db
          .from(Tables.doctors)
          .select('*, specialities(*), doctor_education(*)')
          .eq('id', widget.doctorId)
          .single();

      final reviewsRes = await db
          .from(Tables.reviews)
          .select('*')
          .eq('doctor_id', widget.doctorId)
          .order('created_at', ascending: false)
          .limit(5) as List;

      final scheduleRes = await db
          .from(Tables.doctorSchedules)
          .select('*')
          .eq('doctor_id', widget.doctorId)
          .eq('is_active', true)
          .order('day_of_week') as List;

      double avgRating = 0.0;
      if (reviewsRes.isNotEmpty) {
        double total = 0;
        for (var r in reviewsRes) {
          total += (r['rating'] as num).toDouble();
        }
        avgRating = total / reviewsRes.length;
      }

      if (mounted) {
        setState(() {
          _doctor = Doctor.fromJson(doctorRes);
          _reviews = reviewsRes.map((e) => Review.fromJson(e)).toList();
          _activeSchedules = scheduleRes.map((e) => DoctorSchedule.fromJson(e)).toList();
          _calculatedAvgRating = avgRating;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteDoctor() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Remove Doctor Profile'),
        content: const Text('Are you sure you want to proceed? This will permanently wipe related operational schedules and active slots.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel')
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, elevation: 0),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Profile', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await SupabaseConfig.client.from(Tables.doctors).delete().eq('id', widget.doctorId);
        if (!mounted) return;
        context.go('/admin/doctors');
      } catch (e) {
        if (!mounted) return;
      }
    }
  }

  String _formatTime(String time24) {
    try {
      final parts = time24.split(':');
      final dt = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
      return DateFormat('h:mm a').format(dt);
    } catch (_) {
      return time24;
    }
  }

  String _formatActiveDaysShort(List<DoctorSchedule> schedules) {
    if (schedules.isEmpty) return 'N/A';
    final days = schedules.map((e) => e.dayOfWeek).toSet().toList()..sort();
    List<String> groups = [];
    int start = days.first;
    int end = days.first;

    for (int i = 1; i < days.length; i++) {
      if (days[i] == end + 1) {
        end = days[i];
      } else {
        groups.add(start == end ? _shortDayNames[start] : '${_shortDayNames[start]}-${_shortDayNames[end]}');
        start = days[i];
        end = days[i];
      }
    }
    groups.add(start == end ? _shortDayNames[start] : '${_shortDayNames[start]}-${_shortDayNames[end]}');
    return groups.join(', ');
  }

  String _formatActiveDaysFull(List<DoctorSchedule> schedules) {
    if (schedules.isEmpty) return 'No active schedule';
    final days = schedules.map((e) => e.dayOfWeek).toSet().toList()..sort();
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
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.primary)));
    if (_doctor == null) return const Scaffold(body: Center(child: Text('Doctor profile data unresolvable.')));

    final doctor = _doctor!;
    final String phone = doctor.phone ?? 'Not provided';
    final String email = doctor.email ?? 'Not provided';

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;
        final activeAccent = isDark ? AppTheme.accent : AppTheme.primary;

        return Scaffold(
          backgroundColor: AppTheme.bgPage,
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: _activeSchedules.isNotEmpty ? 240 : 220,
                pinned: true,
                elevation: 0,
                backgroundColor: isDark ? const Color(0xFF1E293B) : AppTheme.primary,
                leading: GestureDetector(
                  onTap: () => context.go('/admin/doctors'),
                  child: Container(
                    margin: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.bgInput : Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                  ),
                ),
                actions: [
                  if (widget.isAdmin) ...[
                    IconButton(
                      icon: _AppBarActionIcon(icon: Icons.edit_rounded, color: Colors.white, isDark: isDark),
                      onPressed: () => context.go('/admin/doctors/${widget.doctorId}/edit'),
                    ),
                    IconButton(
                      icon: _AppBarActionIcon(icon: Icons.delete_outline_rounded, color: AppTheme.error, isDark: isDark),
                      onPressed: _deleteDoctor,
                    ),
                    const SizedBox(width: 12),
                  ],
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : AppTheme.primary,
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
                                  color: isDark ? AppTheme.bgCard : Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: DoctorAvatar(photoUrl: doctor.photoUrl, name: doctor.name, size: 74),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      doctor.name,
                                      style: AppText.h2.copyWith(color: Colors.white, fontSize: 22, height: 1.2),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    if (doctor.speciality != null)
                                      Text(
                                        doctor.speciality!.name,
                                        style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
                                      ),
                                    const SizedBox(height: 8),
                                    StatusBadge.forText(doctor.status.name),

                                    if (_activeSchedules.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.black.withOpacity(0.3) : Colors.white.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            Icon(Icons.event_available_rounded, size: 14, color: isDark ? AppTheme.accent : Colors.white),
                                            const SizedBox(width: 8),
                                            Expanded(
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
                          Expanded(child: _MetricGridItem(icon: Icons.workspace_premium_outlined, label: 'Experience', value: '${doctor.experienceYears ?? 0} Yrs', isDark: isDark)),
                          const SizedBox(width: 16),
                          Expanded(child: _MetricGridItem(icon: null, isTaka: true, label: 'Consultation', value: doctor.fee.toStringAsFixed(0), isDark: isDark)),
                          const SizedBox(width: 16),
                          Expanded(child: _MetricGridItem(icon: Icons.star_outline_rounded, label: 'Avg Rating', value: _calculatedAvgRating > 0 ? _calculatedAvgRating.toStringAsFixed(1) : 'N/A', isDark: isDark, isRating: true)),
                        ],
                      ),
                      const SizedBox(height: 36),

                      if (widget.isAdmin) ...[
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 18, color: Colors.white),
                                  label: const Text('View Live Schedule', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: activeAccent,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: () => context.go('/admin/schedule/${widget.doctorId}'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: OutlinedButton.icon(
                                  icon: Icon(Icons.tune_rounded, size: 18, color: AppTheme.textPrimary),
                                  label: Text('Modify Profile', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: AppTheme.border, width: 1.5),
                                    backgroundColor: isDark ? Colors.transparent : Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: () => context.go('/admin/doctors/${widget.doctorId}/edit'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.calendar_month_rounded, size: 18, color: Colors.white),
                                  label: const Text('Book Appointment', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: activeAccent,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: () => _showLiveBookingModal(context),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: OutlinedButton.icon(
                                  icon: Icon(Icons.rate_review_outlined, size: 18, color: AppTheme.textPrimary),
                                  label: Text('Give Review', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: AppTheme.border, width: 1.5),
                                    backgroundColor: isDark ? Colors.transparent : Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  onPressed: () => _showWriteReviewModal(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 40),

                      Text('Professional Biography', style: AppText.h3),
                      const SizedBox(height: 16),
                      Text(
                        doctor.bio ?? 'No bio details provided.',
                        style: AppText.bodyMd.copyWith(height: 1.8, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 32),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isDark ? AppTheme.border : Colors.grey.shade300, width: 1.5),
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
                            Text('Contact Information', style: AppText.titleSm.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: activeAccent.withOpacity(0.1), shape: BoxShape.circle),
                                  child: Icon(Icons.phone_outlined, size: 18, color: activeAccent),
                                ),
                                const SizedBox(width: 16),
                                Text(phone, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w500)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: activeAccent.withOpacity(0.1), shape: BoxShape.circle),
                                  child: Icon(Icons.email_outlined, size: 18, color: activeAccent),
                                ),
                                const SizedBox(width: 16),
                                Expanded(child: Text(email, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),

                      if (doctor.education.isNotEmpty) ...[
                        Text('Education Background', style: AppText.h3),
                        const SizedBox(height: 20),
                        ...doctor.education.map((edu) => _EducationTimelineTile(edu: edu)),
                        const SizedBox(height: 32),
                      ],

                      if (_reviews.isNotEmpty) ...[
                        Text('Recent Reviews', style: AppText.h3),
                        const SizedBox(height: 20),
                        ..._reviews.map((r) => _FeedbackItemCard(review: r)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLiveBookingModal(BuildContext context) {
    DateTime selectedDate = DateTime.now();
    List<dynamic> availableSlots = [];
    dynamic selectedSlot;
    bool modalLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {

          Future<void> fetchLiveSlotsForDate(DateTime date) async {
            setModalState(() => modalLoading = true);
            try {
              final dateStr = DateFormat('yyyy-MM-dd').format(date);
              final res = await SupabaseConfig.client
                  .from(Tables.timeSlots)
                  .select('*')
                  .eq('doctor_id', widget.doctorId)
                  .eq('slot_date', dateStr)
                  .eq('status', 'available')
                  .order('start_time');
              setModalState(() {
                availableSlots = res as List;
                selectedSlot = null;
                modalLoading = false;
              });
            } catch (_) {
              setModalState(() => modalLoading = false);
            }
          }

          if (availableSlots.isEmpty && !modalLoading && selectedSlot == null) {
            fetchLiveSlotsForDate(selectedDate);
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(context).viewInsets.bottom + 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Schedule Appointment', style: AppText.h3),
                const SizedBox(height: 24),
                Text('Select Date', style: AppText.label),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) {
                      setModalState(() => selectedDate = picked);
                      await fetchLiveSlotsForDate(picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppTheme.bgPage, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_rounded, size: 20, color: AppTheme.primary),
                        const SizedBox(width: 16),
                        Text(DateFormat('EEEE, MMMM d, yyyy').format(selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Spacer(),
                        const Icon(Icons.expand_more_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text('Available Time Slots (${availableSlots.length})', style: AppText.label),
                const SizedBox(height: 16),

                if (modalLoading)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                else if (availableSlots.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text('No active slots generated for this day.', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600)),
                  )
                else
                  SizedBox(
                    height: 200,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 12, runSpacing: 12,
                        children: availableSlots.map((slot) {
                          final isSelected = selectedSlot?['id'] == slot['id'];
                          final timeStr = '${slot['start_time'].substring(0, 5)} - ${slot['end_time'].substring(0, 5)}';
                          return GestureDetector(
                            onTap: () => setModalState(() => selectedSlot = slot),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isSelected ? AppTheme.primary : AppTheme.primary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: isSelected ? AppTheme.primary : AppTheme.primary.withOpacity(0.15)),
                              ),
                              child: Text(timeStr, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppTheme.primary)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: selectedSlot == null ? null : () async {
                      try {
                        final currentUserId = SupabaseConfig.auth.currentUser!.id;

                        await SupabaseConfig.client.from(Tables.appointments).insert({
                          'doctor_id': widget.doctorId,
                          'slot_id': selectedSlot['id'],
                          'patient_id': currentUserId,
                          'schedule_id': selectedSlot['schedule_id'],
                          'status': 'pending',
                        });

                        await SupabaseConfig.client.from(Tables.timeSlots).update({'status': 'booked'}).eq('id', selectedSlot['id']);

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Appointment Reserved Successfully!'), backgroundColor: AppTheme.success),
                          );
                        }
                        _load();
                      } catch (err) {
                        debugPrint('Booking reservation transaction error: $err');
                      }
                    },
                    child: const Text('Confirm Booking Plan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showWriteReviewModal(BuildContext context) {
    int chosenStars = 5;
    final commentCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(context).viewInsets.bottom + 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share Your Experience', style: AppText.h3),
              const SizedBox(height: 28),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    return IconButton(
                      icon: Icon(starIndex <= chosenStars ? Icons.star_rounded : Icons.star_border_rounded, color: const Color(0xFFF59E0B), size: 40),
                      onPressed: () => setModalState(() => chosenStars = starIndex),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: commentCtrl,
                maxLines: 4,
                style: TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Write your transparent clinic feedback review here...',
                  filled: true,
                  fillColor: AppTheme.bgPage,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: () async {
                    if (commentCtrl.text.trim().isEmpty) return;
                    try {
                      final currentUserId = SupabaseConfig.auth.currentUser!.id;

                      await SupabaseConfig.client.from(Tables.reviews).insert({
                        'doctor_id': widget.doctorId,
                        'patient_id': currentUserId,
                        'rating': chosenStars,
                        'comment': commentCtrl.text.trim(),
                      });

                      if (context.mounted) Navigator.pop(context);
                      _load();
                    } catch (err) {}
                  },
                  child: const Text('Submit Feedback', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppBarActionIcon extends StatelessWidget {
  final IconData icon; final Color color; final bool isDark;
  const _AppBarActionIcon({required this.icon, required this.color, required this.isDark});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: isDark ? AppTheme.bgInput : Colors.white.withOpacity(0.25),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: 18),
  );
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
    decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.border)),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: isRating ? const Color(0xFFFFF7ED) : AppTheme.primary.withOpacity(0.08), shape: BoxShape.circle),
          child: isTaka
              ? Text('৳', style: TextStyle(fontSize: 20, color: isDark ? AppTheme.accent : AppTheme.primary, fontWeight: FontWeight.bold, height: 1.1))
              : Icon(icon, size: 20, color: isRating ? const Color(0xFFF59E0B) : (isDark ? AppTheme.accent : AppTheme.primary)),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppText.titleSm.copyWith(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w500, color: isDark ? Colors.white60 : AppTheme.textSecondary)),
      ],
    ),
  );
}

class _EducationTimelineTile extends StatelessWidget {
  final DoctorEducation edu; const _EducationTimelineTile({required this.edu});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 12, height: 12, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.8), shape: BoxShape.circle)),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(edu.degree, style: AppText.titleSm.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('${edu.institution}${edu.year != null ? '  •  Class of ${edu.year}' : ''}', style: AppText.bodyMd.copyWith(fontSize: 14, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _FeedbackItemCard extends StatelessWidget {
  final Review review; const _FeedbackItemCard({required this.review});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.border)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [StarRating(rating: review.rating.toDouble(), showNumber: true), const Spacer(), StatusBadge.forText(review.status.name)]),
        if (review.comment != null && review.comment!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.bgPage, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border.withOpacity(0.5))),
            child: Text('"${review.comment!}"', style: AppText.bodyMd.copyWith(fontSize: 14, fontStyle: FontStyle.italic, height: 1.5)),
          ),
        ],
      ],
    ),
  );
}