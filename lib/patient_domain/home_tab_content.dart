import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_page.dart';
import 'patient_receipt_page.dart';
import 'patient_token_page.dart';
import 'dashboard_service.dart';
import 'payment_service.dart';
import 'appointment_history_page.dart';
import 'review_page.dart';
import 'patient_doctor_profile_screen.dart';
import 'patient_theme.dart';
import 'patient_widgets.dart';
import 'profile_service.dart';

class HomeTabContent extends StatefulWidget {
  final Function(String specialityId)? onCategorySelected;

  const HomeTabContent({super.key, this.onCategorySelected});

  @override
  State<HomeTabContent> createState() => _HomeTabContentState();
}

class _HomeTabContentState extends State<HomeTabContent> {
  final DashboardService _backend = DashboardService();
  final PaymentService _paymentService = PaymentService();
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _doctors = [];
  Map<String, dynamic>? _myActiveAppointment;
  bool _isLoading = false;
  String _userName = "Patient";

  final ProfileService _profileService = ProfileService();

  @override
  void initState() {
    super.initState();
    _fetchPatientFullName();
    _fetchDoctors();
    _fetchActiveAppointment();
  }

  Future<void> _fetchPatientFullName() async {
    try {
      final profile = await _profileService.getProfileData();
      if (profile != null && mounted) {
        setState(() {
          _userName = profile.name.trim().isNotEmpty ? profile.name : "Patient";
        });
      }
    } catch (e) {
      debugPrint('Dashboard name fetch failed: $e');
    }
  }

  Future<void> _fetchDoctors() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await _backend.getAllDoctors();
      if (mounted) {
        setState(() {
          _doctors = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching doctors: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchActiveAppointment() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final res = await _supabase
          .from('appointments')
          .select('*, doctors(*), doctor_schedules(*)')
          .eq('patient_id', user.id)
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (mounted && res != null) {
        setState(() {
          _myActiveAppointment = res;
        });
        _listenToLiveUpdates(res['id'].toString());
      }
    } catch (e) {
      debugPrint('Error fetching active appointment: $e');
    }
  }

  void _listenToLiveUpdates(String id) {
    _backend.streamAppointmentUpdates(id).listen((data) {
      if (data.isNotEmpty && mounted) {
        setState(() => _myActiveAppointment = data.first);
      }
    });
  }

  Future<void> _handleCancel() async {
    if (_myActiveAppointment == null) return;
    setState(() => _isLoading = true);
    final done = await _paymentService.requestRefund(appointmentId: _myActiveAppointment!['id'].toString());

    if (!mounted) return;
    if (done) {
      setState(() {
        _myActiveAppointment = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Appointment Cancelled Successfully!'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() => _isLoading = false);
  }

  void _openDoctorSelection() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    setState(() => _isLoading = true);
    final specialities = await _backend.getSpecialities();
    setState(() => _isLoading = false);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            String? selectedSpecialityId;

            List<Map<String, dynamic>> filteredDoctors = _doctors;
            if (selectedSpecialityId != null) {
              filteredDoctors = _doctors.where((doc) => doc['speciality_id'] == selectedSpecialityId).toList();
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              padding: const EdgeInsets.only(top: 20, left: 20, right: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Select Doctor', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (specialities.isNotEmpty)
                    SizedBox(
                      height: 40,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: specialities.length + 1,
                        itemBuilder: (context, i) {
                          final isAllOption = i == 0;
                          final specId = isAllOption ? null : specialities[i - 1]['id'].toString();
                          final specName = isAllOption ? 'All' : specialities[i - 1]['name'].toString();
                          final isSelected = selectedSpecialityId == specId;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(specName),
                              selected: isSelected,
                              selectedColor: Colors.teal,
                              backgroundColor: isDark ? const Color(0xFF334155) : Colors.grey.shade100,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                                fontSize: 13,
                              ),
                              side: BorderSide.none,
                              onSelected: (selected) {
                                setModalState(() {
                                  selectedSpecialityId = selected ? specId : null;
                                });

                                if (selected && specId != null) {
                                  Navigator.pop(context);

                                  if (widget.onCategorySelected != null) {
                                    widget.onCategorySelected!(specId);
                                  }
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: filteredDoctors.isEmpty
                        ? Center(child: Text('No doctors found in this category.', style: TextStyle(color: Colors.grey.shade500)))
                        : ListView.builder(
                      itemCount: filteredDoctors.length,
                      itemBuilder: (context, idx) {
                        final doc = filteredDoctors[idx];

                        String docDept = 'General Consultation';
                        if (doc['specialities'] != null && doc['specialities']['name'] != null) {
                          docDept = doc['specialities']['name'];
                        } else if (doc['dept'] != null) {
                          docDept = doc['dept'];
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: isDark ? Colors.transparent : Colors.grey.shade200),
                            borderRadius: BorderRadius.circular(16),
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: Colors.teal.withOpacity(0.1),
                              child: const Icon(Icons.person, color: Colors.teal),
                            ),
                            title: Text(
                              doc['name'] ?? 'Unknown',
                              style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                            ),
                            subtitle: Text(
                              docDept,
                              style: const TextStyle(color: Colors.teal, fontSize: 13),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.push(context, MaterialPageRoute(builder: (context) => PatientDoctorProfileScreen(doctorId: doc['id'].toString())));
                            },
                          ),
                        );
                      },
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _handleReviewAction() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ReviewPage(
          isDoctorReview: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('CareQueue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 25)),
        backgroundColor: Colors.teal,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new notifications yet.')),
              );
            },
          ),
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: Colors.white),
            onPressed: () {
              PatientTheme.themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;

              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isDark ? 'Switching to Light Mode' : 'Switching to Dark Mode'),
                  duration: const Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : Center(
        child: Container(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: double.infinity,
                  decoration: PatientTheme.welcomeGradient(isDark),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hello,', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(_userName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5)),
                          const SizedBox(height: 4),
                          Text('Mount Adora Hospital', style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 14, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.25,
                        children: [
                          BigMenuCard(icon: Icons.badge_rounded, label: 'Find Doctors', subtitle: 'Browse Experts', accentColor: Colors.teal, onTap: _openDoctorSelection, isDark: isDark),
                          BigMenuCard(icon: Icons.assignment_turned_in_rounded, label: 'My Appoinments', subtitle: 'View Schedules', accentColor: Colors.blue, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AppointmentHistoryPage())), isDark: isDark),
                          BigMenuCard(
                            icon: Icons.confirmation_number_rounded,
                            label: 'Live Token',
                            subtitle: 'Track Position',
                            accentColor: Colors.orange,
                            onTap: () async {

                              final needsRefresh = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const PatientTokenPage()),
                              );
                              if (needsRefresh == true) {
                                _fetchPatientFullName();
                                _fetchActiveAppointment();
                              }
                            },
                            isDark: isDark,
                          ),
                          BigMenuCard(
                            icon: Icons.forum_rounded,
                            label: 'Live Chat',
                            subtitle: 'Support Desk',
                            accentColor: Colors.purple,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const ChatHelpTabContent()),
                              );
                            },
                            isDark: isDark,
                          ),                        ],
                      ),
                      const SizedBox(height: 28),

                      Text('Quick Actions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? PatientTheme.textDark : PatientTheme.textLight)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: QuickActionRowItem(icon: Icons.star_rounded, label: 'Reviews', elementColor: Colors.amber.shade800, onTap: _handleReviewAction, isDark: isDark)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: QuickActionRowItem(
                              icon: Icons.receipt_long_rounded,
                              label: 'Receipts',
                              elementColor: Colors.indigo,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const PatientReceiptPage()),
                                );
                              },
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Announcements', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? PatientTheme.textDark : PatientTheme.textLight)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isDark ? Colors.transparent : Colors.grey.shade100),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.campaign_rounded, color: Colors.blue, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Mount Adora Hospital Notice', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Cardiology OPD will be closed June 24. Emergency operations and critical support desks will remain open 24/7.',
                                    style: TextStyle(fontSize: 11, height: 1.5, color: isDark ? Colors.grey.shade300 : Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}