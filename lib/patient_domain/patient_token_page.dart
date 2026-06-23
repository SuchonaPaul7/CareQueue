import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';


class PatientTokenPage extends StatefulWidget {
  final String? doctorId;

  const PatientTokenPage({super.key, this.doctorId});

  @override
  State<PatientTokenPage> createState() => _PatientTokenPageState();
}

class _PatientTokenPageState extends State<PatientTokenPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _allActiveAppointments = [];
  Map<String, dynamic>? _selectedAppointment;

  DateTime _filterDate = DateTime.now();
  bool _fetching = true;

  @override
  void initState() {
    super.initState();
    _fetchDayActiveTokens();
  }

  Future<void> _fetchDayActiveTokens() async {
    try {
      if (mounted) setState(() => _fetching = true);

      final user = _supabase.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => _fetching = false);
        return;
      }

      var query = _supabase
          .from('appointments')
          .select('*, doctors(*, specialities(*)), doctor_schedules(*), time_slots(*)')
          .eq('patient_id', user.id)
          .or('status.eq.confirmed,status.eq.pending');

      if (widget.doctorId != null) {
        query = query.eq('doctor_id', widget.doctorId!);
      }

      final List<dynamic> res = await query.order('created_at', ascending: false);
      final List<Map<String, dynamic>> appointments = List<Map<String, dynamic>>.from(res);

      if (mounted) {
        setState(() {
          _allActiveAppointments = appointments;
          _applyFilters(appointments);
          _fetching = false;
        });
      }
    } catch (e) {
      debugPrint("Live Queue Tracking Fetch Error: $e");
      if (mounted) setState(() => _fetching = false);
    }
  }

  void _applyFilters(List<Map<String, dynamic>> appointments) {
    if (appointments.isEmpty) {
      _selectedAppointment = null;
      return;
    }

    final String selectedTargetDateStr = DateFormat('yyyy-MM-dd').format(_filterDate);

    try {
      _selectedAppointment = appointments.firstWhere(
              (appt) {
            final slot = appt['time_slots'] as Map<String, dynamic>?;
            final String slotDate = slot?['slot_date']?.toString() ?? '';
            return slotDate == selectedTargetDateStr;
          }
      );
    } catch (_) {
      _selectedAppointment = appointments.isNotEmpty ? appointments.first : null;

      if (_selectedAppointment != null) {
        final slot = _selectedAppointment!['time_slots'] as Map<String, dynamic>?;
        if (slot?['slot_date'] != null) {
          _filterDate = DateTime.parse(slot!['slot_date'].toString());
        }
      }
    }
  }

  Future<void> _selectFilterDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _filterDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.teal),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _filterDate) {
      setState(() {
        _filterDate = picked;
        _applyFilters(_allActiveAppointments);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF13132A) : const Color(0xFFF8FAFC);
    final appBarBg = isDark ? Colors.transparent : Colors.teal;
    final accentColor = isDark ? const Color(0xFFA855F7) : Colors.teal;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? Colors.white54 : Colors.grey.shade600;
    final statBoxColor = isDark ? const Color(0xFF1E1E38) : Colors.white;
    final statBorderColor = isDark ? Colors.transparent : Colors.grey.shade200;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: appBarBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/patient');
            }
          }
        ),
        title: const Text(
          'Live Queue Track',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _fetchDayActiveTokens,
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: isDark ? const Color(0xFF1A1A32) : Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_month_rounded, size: 16, color: Colors.teal),
                      label: Text(
                        DateFormat('MMM d, yyyy').format(_filterDate),
                        style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF1E293B), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        side: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _selectFilterDate(context),
                    ),
                  ),
                  const SizedBox(width: 10),

                  if (_allActiveAppointments.isNotEmpty)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Map<String, dynamic>>(
                            value: _selectedAppointment,
                            isExpanded: true,
                            dropdownColor: isDark ? const Color(0xFF1E1E38) : Colors.white,
                            hint: const Text('Select Session', style: TextStyle(fontSize: 12)),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.teal),
                            items: _allActiveAppointments.map((appt) {
                              final doc = appt['doctors'];
                              String specialtyName = 'General';
                              if (doc != null && doc['specialities'] != null && doc['specialities']['name'] != null) {
                                specialtyName = doc['specialities']['name'].toString();
                              } else if (doc != null && doc['dept'] != null) {
                                specialtyName = doc['dept'].toString();
                              }

                              final String docName = doc?['name']?.toString() ?? 'Doctor';

                              return DropdownMenuItem<Map<String, dynamic>>(
                                value: appt,
                                child: Text(
                                  '$docName ($specialtyName)',
                                  style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (newValue) {
                              setState(() {
                                _selectedAppointment = newValue;
                                if (newValue != null) {
                                  final slot = newValue['time_slots'] as Map<String, dynamic>?;
                                  if (slot?['slot_date'] != null) {
                                    _filterDate = DateTime.parse(slot!['slot_date'].toString());
                                  }
                                }
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: _fetching
                  ? Center(child: CircularProgressIndicator(color: accentColor))
                  : _selectedAppointment == null
                  ? _buildEmptyState(accentColor, textColor, subTextColor, isDark)
                  : _buildFullScreenLayout(
                isDark: isDark,
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
                statBoxColor: statBoxColor,
                statBorderColor: statBorderColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenLayout({
    required bool isDark,
    required Color accentColor,
    required Color textColor,
    required Color subTextColor,
    required Color statBoxColor,
    required Color statBorderColor,
  }) {
    final appointment = _selectedAppointment!;
    final doctor = appointment['doctors'];
    final schedule = appointment['doctor_schedules'];
    final slot = appointment['time_slots'] as Map<String, dynamic>?;

    int myToken = appointment['serial_no'] ?? 0;
    int peopleAhead = myToken > 0 ? (myToken - 1) : 0;

    int waitMinutesPerPatient = schedule?['estimated_wait_per_patient'] ?? 30;
    int etaMins = peopleAhead * waitMinutesPerPatient;

    final String doctorName = doctor?['name'] ?? schedule?['doctor_name'] ?? 'Dr. Specialist';

    String doctorDept = 'General Consultation';
    if (doctor != null && doctor['specialities'] != null && doctor['specialities']['name'] != null) {
      doctorDept = doctor['specialities']['name'].toString();
    } else if (doctor != null && doctor['dept'] != null) {
      doctorDept = doctor['dept'].toString();
    }

    final String appointmentDisplayDate = slot?['slot_date']?.toString()
        ?? appointment['appointment_date']?.toString()
        ?? 'N/A';

    final String rawStart = slot?['start_time']?.toString() ?? '';
    final String rawEnd = slot?['end_time']?.toString() ?? '';

    String appointmentDisplayTime = 'N/A';
    if (rawStart.isNotEmpty && rawEnd.isNotEmpty) {
      appointmentDisplayTime = '${rawStart.substring(0, 5)} - ${rawEnd.substring(0, 5)}';
    }

    final bool isMyTurn = peopleAhead == 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Spacer(flex: 1),
          Text(
            'YOUR TOKEN NUMBER',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: subTextColor, letterSpacing: 1.5),
          ),
          const SizedBox(height: 16),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor, width: 4),
                  boxShadow: [
                    BoxShadow(color: accentColor.withOpacity(0.15), blurRadius: 20, spreadRadius: 2)
                  ],
                ),
              ),
              Text(
                myToken < 10 ? '0$myToken' : '$myToken',
                style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -1),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            doctorName,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 4),
          Text(
            doctorDept,
            style: TextStyle(fontSize: 13, color: accentColor, fontWeight: FontWeight.bold),
          ),
          const Spacer(flex: 1),

          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: statBoxColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statBorderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Text('APPOINTMENT DATE', style: TextStyle(fontSize: 9, color: subTextColor, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(appointmentDisplayDate, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
                  ],
                ),
                Container(width: 1, height: 24, color: isDark ? Colors.white12 : Colors.grey.shade300),
                Column(
                  children: [
                    Text('RESERVED TIME', style: TextStyle(fontSize: 9, color: subTextColor, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(appointmentDisplayTime, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.teal)),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(flex: 1),

          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
                color: statBoxColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statBorderColor),
                boxShadow: isDark ? [] : [
                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)
                ]
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatColumn('Ahead of You', '$peopleAhead', accentColor, subTextColor),
                Container(width: 1, height: 36, color: isDark ? Colors.white12 : Colors.grey.shade300),
                _buildStatColumn('Est. Wait', isMyTurn ? '~0m' : '~${etaMins}m', accentColor, subTextColor),
              ],
            ),
          ),
          const SizedBox(height: 32),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: isMyTurn ? Colors.green.withOpacity(0.1) : (isDark ? statBoxColor : Colors.white),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isMyTurn ? Colors.green : (isDark ? Colors.blue.withOpacity(0.4) : Colors.blue.shade200),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isMyTurn ? Icons.check_circle_outline_rounded : Icons.access_time_rounded, color: isMyTurn ? Colors.green : Colors.blue, size: 16),
                const SizedBox(width: 8),
                Text(
                  isMyTurn ? "It's your turn!" : "Waiting in queue...",
                  style: TextStyle(color: isMyTurn ? Colors.green : Colors.blue, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
          const Spacer(flex: 1),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color valueColor, Color labelColor) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: labelColor, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: valueColor)),
      ],
    );
  }

  Widget _buildEmptyState(Color accentColor, Color textColor, Color subTextColor, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: accentColor.withOpacity(0.2), width: 2),
          ),
          child: Icon(Icons.event_busy_rounded, size: 48, color: accentColor),
        ),
        const SizedBox(height: 20),
        Text('No Active Bookings on This Date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'You do not have any appointments lined up for ${DateFormat('MMMM d, yyyy').format(_filterDate)}. Use the calendar filter above to track other session days.',
            textAlign: TextAlign.center,
            style: TextStyle(color: subTextColor, fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }
}