import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'patient_theme.dart';
import 'payment_page.dart';
import 'dashboard_service.dart';

class BookSlotPage extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final double fee;
  final String scheduleId;

  const BookSlotPage({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.fee,
    required this.scheduleId,
  });

  @override
  State<BookSlotPage> createState() => _BookSlotPageState();
}

class _BookSlotPageState extends State<BookSlotPage> {
  final DashboardService _dashboardService = DashboardService();

  late DateTime _selectedDate;
  late DateTime _currentMonth;
  late DateTime _today;

  List<Map<String, dynamic>> _availableSlots = [];
  Map<String, dynamic>? _selectedSlot;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    DateTime now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _selectedDate = _today;
    _currentMonth = DateTime(now.year, now.month, 1);

    _fetchSlots();
  }

  Future<void> _fetchSlots() async {
    setState(() {
      _isLoading = true;
      _selectedSlot = null;
    });

    String dateString = DateFormat('yyyy-MM-dd').format(_selectedDate);
    await _dashboardService.debugSlots(widget.doctorId);

    final slots = await _dashboardService.getSlotsForDate(widget.doctorId, dateString);
    final DateTime now = DateTime.now();
    final bool isSelectingToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    setState(() {
      final seenTimes = <String>{};
      final uniqueSlots = <Map<String, dynamic>>[];

      for (var slot in slots) {
        final String rawStartTime = slot['start_time'].toString();
        final String timeKey = rawStartTime.substring(0, 5);

        if (!seenTimes.contains(timeKey)) {

          if (isSelectingToday) {
            try {
              final List<String> parts = rawStartTime.split(':');
              final int slotHour = int.parse(parts[0]);
              final int slotMinute = int.parse(parts[1]);
              final DateTime slotDateTime = DateTime(
                  now.year, now.month, now.day, slotHour, slotMinute
              );

              if (slotDateTime.isBefore(now)) {
                continue;
              }
            } catch (e) {
              debugPrint("Time parsing exception encountered: $e");
            }
          }

          seenTimes.add(timeKey);
          uniqueSlots.add(slot);
        }
      }

      _availableSlots = uniqueSlots;
      _isLoading = false;
    });
  }
  Widget _buildGridCalendar(bool isDark) {
    int daysInMonth = DateUtils.getDaysInMonth(_currentMonth.year, _currentMonth.month);
    int firstDayOffset = DateTime(_currentMonth.year, _currentMonth.month, 1).weekday % 7;

    const List<String> weekDays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? PatientTheme.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left, color: isDark ? Colors.white70 : Colors.black54),
                onPressed: () => setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1)),
              ),
              Text(DateFormat('MMMM yyyy').format(_currentMonth), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              IconButton(
                icon: Icon(Icons.chevron_right, color: isDark ? Colors.white70 : Colors.black54),
                onPressed: () => setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDays.map((day) =>
                Expanded(
                    child: Center(
                        child: Text(
                            day,
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade500, fontSize: 12)
                        )
                    )
                )
            ).toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 8, crossAxisSpacing: 8),
            itemCount: daysInMonth + firstDayOffset,
            itemBuilder: (context, index) {
              if (index < firstDayOffset) return const SizedBox();
              int day = index - firstDayOffset + 1;
              DateTime cellDate = DateTime(_currentMonth.year, _currentMonth.month, day);
              bool isPast = cellDate.isBefore(_today);
              bool isSelected = cellDate.isAtSameMomentAs(_selectedDate);

              return GestureDetector(
                onTap: isPast ? null : () {
                  setState(() => _selectedDate = cellDate);
                  _fetchSlots();
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: isSelected ? Colors.teal : Colors.transparent, shape: BoxShape.circle),
                  child: Text('$day', style: TextStyle(color: isPast ? Colors.grey : (isSelected ? Colors.white : (isDark ? Colors.white : Colors.black)))),
                ),
              );
            },
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final unselectedSlotBg = isDark ? PatientTheme.cardDark : Colors.white;
    final unselectedSlotBorder = isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    final unselectedSlotText = isDark ? Colors.grey.shade300 : const Color(0xFF334155);

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        title: Text(
            'Select Date & Time',
            style: TextStyle(
                color: labelColor,
                fontWeight: FontWeight.bold,
                fontSize: 20
            )
        ),
        backgroundColor: isDark ? PatientTheme.cardDark : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: labelColor, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildGridCalendar(isDark),
                  const SizedBox(height: 32),

                  Text(
                    'Available Slots',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: labelColor),
                  ),
                  const SizedBox(height: 16),

                  if (_isLoading)
                    const Center(child: CircularProgressIndicator(color: Colors.teal))
                  else if (_availableSlots.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Text("No slots available for this date.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                      ),
                    )
                  else Wrap(
                      spacing: 12, runSpacing: 12,
                      children: _availableSlots.map((slot) {
                        final isSelected = _selectedSlot?['id'] == slot['id'];
                        final timeText = "${slot['start_time'].toString().substring(0, 5)}";

                        return GestureDetector(
                          onTap: () => setState(() => _selectedSlot = slot),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.teal : unselectedSlotBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isSelected ? Colors.teal : unselectedSlotBorder, width: 1.5),
                              boxShadow: isSelected ? [
                                BoxShadow(color: Colors.teal.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 2))
                              ] : [],
                            ),
                            child: Text(
                              timeText,
                              style: TextStyle(
                                  color: isSelected ? Colors.white : unselectedSlotText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),

          if (_selectedSlot != null)
            SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: isDark ? PatientTheme.cardDark : Colors.white,
                  border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      final bool? bookingCompleted = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PaymentPage(
                            doctorId: widget.doctorId,
                            doctorName: widget.doctorName,
                            fee: widget.fee,
                            scheduleId: widget.scheduleId,
                            selectedDate: _selectedDate,
                            selectedSlotString: "${_selectedSlot!['start_time']} - ${_selectedSlot!['end_time']}",
                            slotId: _selectedSlot!['id'],
                          ),
                        ),
                      );

                      if (bookingCompleted == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    child: const Text('Proceed to Payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}