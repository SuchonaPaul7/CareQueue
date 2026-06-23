import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';

class ScheduleScreen extends StatefulWidget {
  final String? doctorId;
  const ScheduleScreen({super.key, this.doctorId});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Doctor> _doctors = [];
  List<Speciality> _specialities = [];

  Speciality? _selectedSpeciality;
  Doctor? _selectedDoctor;

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadDoctorsAndSpecialities();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctorsAndSpecialities() async {
    try {
      final res = await SupabaseConfig.client
          .from(Tables.doctors)
          .select('id, name, photo_url, speciality_id, status, fee, specialities(id, name)')
          .eq('status', 'active')
          .order('name') as List;

      final doctors = res.map((e) => Doctor.fromJson(e)).toList();

      final Map<String, Speciality> uniqueSpecs = {};
      for (var doc in doctors) {
        if (doc.speciality != null) {
          uniqueSpecs[doc.speciality!.id] = doc.speciality!;
        }
      }

      if (mounted) {
        setState(() {
          _doctors = doctors;
          _specialities = uniqueSpecs.values.toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          if (widget.doctorId != null) {
            _selectedDoctor = doctors.firstWhere(
                  (d) => d.id == widget.doctorId,
              orElse: () => doctors.first,
            );
            if (_selectedDoctor?.speciality != null) {
              _selectedSpeciality = _specialities.firstWhere(
                      (s) => s.id == _selectedDoctor!.speciality!.id,
                  orElse: () => _specialities.first
              );
            }
          }
          else if (_specialities.isNotEmpty) {
            _selectedSpeciality = _specialities.first;
            final docsInSpec = _doctors.where((d) => d.speciality?.id == _selectedSpeciality!.id).toList();
            if (docsInSpec.isNotEmpty) {
              _selectedDoctor = docsInSpec.first;
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading doctors schedule roster metadata: $e');
    }
  }

  void _onSpecialityChanged(Speciality? s) {
    if (s == null) return;
    setState(() {
      _selectedSpeciality = s;
      final docsInSpec = _doctors.where((d) => d.speciality?.id == s.id).toList();
      _selectedDoctor = docsInSpec.isNotEmpty ? docsInSpec.first : null;
    });
  }

  void _onDoctorChanged(Doctor? d) => setState(() => _selectedDoctor = d);
  void _onDateChanged(DateTime d) => setState(() => _selectedDate = d);

  @override
  Widget build(BuildContext context) {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final isPastDate = _selectedDate.isBefore(today);

    return ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, currentMode, _) {
          final isDark = currentMode == ThemeMode.dark;
          final activeAccent = isDark ? AppTheme.accent : AppTheme.primary;

          return Scaffold(
            backgroundColor: AppTheme.bgPage,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: Row(
                        children: [
                          // --- SMART BACK BUTTON ---
                          if (widget.doctorId != null) ...[
                            GestureDetector(
                              onTap: () => context.pop(),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                color: AppTheme.bgCard,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.border),
                                ),
                                child: Icon(Icons.arrow_back_rounded, size: 20, color: AppTheme.textPrimary),
                              )),
                          ],
                          Text('Schedule Manager', style: AppText.h2),
                          const Spacer(),
                          if (_selectedDoctor != null && !isPastDate)
                            GestureDetector(
                              onTap: () => _showGenerateSlotsDialog(_selectedDoctor!),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primary.withOpacity(0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    )
                                  ],
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 14),
                                    SizedBox(width: 6),
                                    Text('Generate', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: _doctors.isEmpty || _specialities.isEmpty
                        ? ShimmerBox(width: double.infinity, height: 56, radius: 14.0)
                        : Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Speciality>(
                                isExpanded: true,
                                dropdownColor: AppTheme.bgCard,
                                value: _selectedSpeciality,
                                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                                items: _specialities.map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.name, style: AppText.titleSm, overflow: TextOverflow.ellipsis),
                                )).toList(),
                                onChanged: _onSpecialityChanged,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Doctor>(
                                isExpanded: true,
                                dropdownColor: AppTheme.bgCard,
                                hint: Text('Select Doctor', style: TextStyle(color: AppTheme.textHint, fontSize: 13)),
                                value: _selectedDoctor,
                                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                                items: _doctors
                                    .where((d) => d.speciality?.id == _selectedSpeciality?.id)
                                    .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text('Dr. ${d.name}', style: AppText.titleSm, overflow: TextOverflow.ellipsis),
                                )).toList(),
                                onChanged: _onDoctorChanged,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_selectedDoctor == null)
                    const Expanded(
                      child: EmptyState(
                        icon: Icons.calendar_month_outlined,
                        title: 'Select a doctor profile',
                        subtitle: 'Choose an active medical profile path to track upcoming schedules.',
                      ),
                    )
                  else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: AppTheme.bgInput, borderRadius: BorderRadius.circular(14)),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                              color: AppTheme.primary,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(color: AppTheme.primary.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, 2))
                              ]
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          labelColor: Colors.white,
                          unselectedLabelColor: AppTheme.textSecondary,
                          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          dividerColor: Colors.transparent,
                          tabs: const [Tab(text: 'Active Day Slots'), Tab(text: 'Weekly Template')],
                        ),
                      ),
                    ),

                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _DaySlotView(
                            doctor: _selectedDoctor!,
                            selectedDate: _selectedDate,
                            onDateChanged: _onDateChanged,
                            activeAccent: activeAccent,
                          ),
                          _WeeklyTemplateView(doctor: _selectedDoctor!),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
    );
  }

  void _showGenerateSlotsDialog(Doctor doctor) {
    showDialog(
      context: context,
      builder: (_) => _GenerateSlotsDialog(
        doctor: doctor,
        onGenerated: () => setState(() {}),
      ),
    );
  }
}

class _DaySlotView extends StatefulWidget {
  final Doctor doctor;
  final DateTime selectedDate;
  final void Function(DateTime) onDateChanged;
  final Color activeAccent;

  const _DaySlotView({
    super.key,
    required this.doctor,
    required this.selectedDate,
    required this.onDateChanged,
    required this.activeAccent,
  });

  @override
  State<_DaySlotView> createState() => _DaySlotViewState();
}

class _DaySlotViewState extends State<_DaySlotView> {
  List<TimeSlot> _slots = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_DaySlotView old) {
    super.didUpdateWidget(old);
    if (old.selectedDate != widget.selectedDate || old.doctor.id != widget.doctor.id) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    try {
      final res = await SupabaseConfig.client
          .from(Tables.timeSlots)
          .select('*')
          .eq('doctor_id', widget.doctor.id!)
          .eq('slot_date', dateStr)
          .order('start_time') as List;
      if (mounted) {
        setState(() {
          _slots = res.map((e) => TimeSlot.fromJson(e)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleBlock(TimeSlot slot) async {
    final newStatus = slot.status == SlotStatus.blocked ? 'available' : 'blocked';
    await SupabaseConfig.client
        .from(Tables.timeSlots)
        .update({'status': newStatus})
        .eq('id', slot.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 30),
        children: [

          Container(
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: TableCalendar(
              firstDay: DateTime.now().subtract(const Duration(days: 30)),
              lastDay: DateTime.now().add(const Duration(days: 60)),
              focusedDay: widget.selectedDate,
              selectedDayPredicate: (d) => isSameDay(d, widget.selectedDate),
              onDaySelected: (selected, _) => widget.onDateChanged(selected),
              calendarStyle: CalendarStyle(
                selectedDecoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                todayDecoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.15), shape: BoxShape.circle),
                todayTextStyle: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w800),
                selectedTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                defaultTextStyle: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                outsideTextStyle: TextStyle(color: AppTheme.textHint.withOpacity(0.4), fontSize: 13),
                disabledTextStyle: TextStyle(color: AppTheme.textHint.withOpacity(0.2), fontSize: 13),
                weekendTextStyle: const TextStyle(color: AppTheme.error, fontSize: 13, fontWeight: FontWeight.w600),
                outsideDaysVisible: false,
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold),
                weekendStyle: const TextStyle(color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold),
                leftChevronIcon: Icon(Icons.chevron_left_rounded, color: AppTheme.textSecondary, size: 22),
                rightChevronIcon: Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 22),
              ),
              rowHeight: 44,
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Row(
              children: [
                Text(DateFormat('EEEE, MMM d').format(widget.selectedDate), style: AppText.titleSm),
                const Spacer(),
                const _LegendDot(color: AppTheme.success, label: 'Available'),
                const SizedBox(width: 8),
                const _LegendDot(color: AppTheme.info, label: 'Booked'),
                const SizedBox(width: 8),
                _LegendDot(color: AppTheme.textHint, label: 'Blocked'),
              ],
            ),
          ),


          if (_loading)
            ...List.generate(4, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: ShimmerBox(width: double.infinity, height: 56.0, radius: 14.0),
            ))
          else if (_slots.isEmpty)
            const EmptyState(
              icon: Icons.schedule_rounded,
              title: 'No open slots generated',
              subtitle: 'Generate daily time intervals using the wizard button above.',
            )
          else
            ..._slots.map((slot) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _SlotTile(
                slot: slot,
                activeAccent: widget.activeAccent,
                onToggleBlock: () => _toggleBlock(slot),
              ),
            )),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  final TimeSlot slot;
  final Color activeAccent;
  final VoidCallback onToggleBlock;

  const _SlotTile({required this.slot, required this.activeAccent, required this.onToggleBlock});

  @override
  Widget build(BuildContext context) {
    final start = slot.startTime.substring(0, 5);
    final end   = slot.endTime.substring(0, 5);


    Color bgColor = AppTheme.bgCard;
    Color dotColor = AppTheme.success;

    if (slot.status == SlotStatus.booked) {
      bgColor = AppTheme.statusActive.withOpacity(AppTheme.isDark ? 0.15 : 1.0);
      dotColor = AppTheme.info;
    } else if (slot.status == SlotStatus.blocked) {
      bgColor = AppTheme.statusInactive.withOpacity(AppTheme.isDark ? 0.15 : 1.0);
      dotColor = AppTheme.textHint;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: slot.status == SlotStatus.available
                ? (AppTheme.isDark ? AppTheme.border : AppTheme.success.withOpacity(0.3))
                : Colors.transparent,
          )
      ),
      child: Row(
        children: [
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 14),
          Text(
              '$start – $end',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)
          ),
          const Spacer(),
          StatusBadge.forText(slot.status.name),
          const SizedBox(width: 16),
          if (slot.status != SlotStatus.booked)
            GestureDetector(
              onTap: onToggleBlock,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.border)
                ),
                child: Icon(
                  slot.status == SlotStatus.blocked ? Icons.lock_open_rounded : Icons.block_rounded,
                  size: 16,
                  color: slot.status == SlotStatus.blocked ? AppTheme.success : AppTheme.error,
                ),
              ),
            ),
          if (slot.status == SlotStatus.booked)
            Icon(Icons.person_rounded, size: 18, color: activeAccent),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w600)),
    ],
  );
}

class _WeeklyTemplateView extends StatefulWidget {
  final Doctor doctor;
  const _WeeklyTemplateView({required this.doctor});

  @override
  State<_WeeklyTemplateView> createState() => _WeeklyTemplateViewState();
}

class _WeeklyTemplateViewState extends State<_WeeklyTemplateView> {
  List<DoctorSchedule> _schedules = [];
  bool _loading = true;

  static const _days = ['Saturday','Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await SupabaseConfig.client
          .from(Tables.doctorSchedules)
          .select('*')
          .eq('doctor_id', widget.doctor.id!)
          .order('day_of_week') as List;
      if (mounted) {
        setState(() {
          _schedules = res.map((e) => DoctorSchedule.fromJson(e)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Center(child: CircularProgressIndicator(color: AppTheme.primary));

    final scheduleMap = {for (var s in _schedules) s.dayOfWeek: s};

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primary.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Set active operative days. Auto-allocation triggers 30-minute block sets across patient booking paths.',
                  style: AppText.bodyMd.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(7, (i) => _DayScheduleTile(
          dayIndex: i,
          dayName: _days[i],
          schedule: scheduleMap[i],
          doctorId: widget.doctor.id!,
          doctorName: widget.doctor.name,
          doctorFee: widget.doctor.fee,
          onSaved: _load,
        )),
      ],
    );
  }
}

class _DayScheduleTile extends StatefulWidget {
  final int dayIndex;
  final String dayName;
  final DoctorSchedule? schedule;
  final String doctorId;
  final String doctorName;
  final double doctorFee;
  final VoidCallback onSaved;
  const _DayScheduleTile({
    required this.dayIndex, required this.dayName,
    required this.schedule, required this.doctorId, required this.doctorName,
    required this.doctorFee, required this.onSaved,
  });

  @override
  State<_DayScheduleTile> createState() => _DayScheduleTileState();
}

class _DayScheduleTileState extends State<_DayScheduleTile> {
  bool _isActive = false;
  TimeOfDay _start = const TimeOfDay(hour: 9,  minute: 0);
  TimeOfDay _end   = const TimeOfDay(hour: 17, minute: 0);

  @override
  void initState() {
    super.initState();
    if (widget.schedule != null) {
      _isActive = widget.schedule!.isActive;
      final s = widget.schedule!.startTime.split(':');
      final e = widget.schedule!.endTime.split(':');
      _start = TimeOfDay(hour: int.parse(s[0]), minute: int.parse(s[1]));
      _end   = TimeOfDay(hour: int.parse(e[0]), minute: int.parse(e[1]));
    }
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  Future<void> _save() async {
    final data = {
      'doctor_id':   widget.doctorId,
      'doctor_name': widget.doctorName,
      'fee':         widget.doctorFee,
      'day_of_week': widget.dayIndex,
      'start_time':  _fmt(_start),
      'end_time':    _fmt(_end),
      'is_active':   _isActive,
    };

    try {
      await SupabaseConfig.client.from(Tables.doctorSchedules).upsert(
        data,
        onConflict: 'doctor_id,day_of_week',
      );
      widget.onSaved();
    } catch (e) {
      debugPrint('Database Schedule Upsert Context Exception Error: $e');
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (_, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppTheme.primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isStart ? _start = picked : _end = picked);
      await _save();
    }
  }

  int get _slotsCount {
    final diff = (_end.hour * 60 + _end.minute) - (_start.hour * 60 + _start.minute);
    return (diff / 30).floor().clamp(0, 99);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: _isActive ? AppTheme.primary.withOpacity(0.4) : AppTheme.border,
            width: _isActive ? 1.5 : 1
        ),
      ),
      child: Column(
        children: [

          Row(
            children: [
              SizedBox(
                width: 85,
                child: Text(
                  widget.dayName,
                  style: AppText.titleSm.copyWith(
                      color: _isActive ? AppTheme.textPrimary : AppTheme.textHint,
                      fontWeight: FontWeight.bold
                  ),
                ),
              ),
              Switch(
                value: _isActive,
                onChanged: (v) { setState(() => _isActive = v); _save(); },
                activeColor: AppTheme.primary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Spacer(),
              if (_isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                      '$_slotsCount slots',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary)
                  ),
                )
              else
                Text('On Leave', style: AppText.bodyMd.copyWith(fontSize: 13, color: AppTheme.textHint)),
            ],
          ),


          if (_isActive) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                    onTap: () => _pickTime(true),
                    child: _TimeChip(time: _start.format(context))
                ),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('to', style: AppText.caption)
                ),
                GestureDetector(
                    onTap: () => _pickTime(false),
                    child: _TimeChip(time: _end.format(context))
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String time;
  const _TimeChip({required this.time});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AppTheme.primary.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
    ),
    child: Text(time, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primary)),
  );
}

class _GenerateSlotsDialog extends StatefulWidget {
  final Doctor doctor;
  final VoidCallback onGenerated;
  const _GenerateSlotsDialog({required this.doctor, required this.onGenerated});

  @override
  State<_GenerateSlotsDialog> createState() => _GenerateSlotsDialogState();
}

class _GenerateSlotsDialogState extends State<_GenerateSlotsDialog> {
  int _days = 7;
  bool _loading = false;
  String? _message;

  Future<void> _generate() async {
    setState(() { _loading = true; _message = null; });
    try {
      final schedRes = await SupabaseConfig.client
          .from(Tables.doctorSchedules)
          .select()
          .eq('doctor_id', widget.doctor.id!)
          .eq('is_active', true) as List;
      final schedules = schedRes.map((e) => DoctorSchedule.fromJson(e)).toList();

      if (schedules.isEmpty) {
        setState(() { _message = 'No active schedule configuration template mapped yet.'; _loading = false; });
        return;
      }

      final schedMap = {for (var s in schedules) s.dayOfWeek: s};
      final now = DateTime.now();
      final slots = <Map<String, dynamic>>[];

      for (int d = 0; d < _days; d++) {
        final date = now.add(Duration(days: d));
        final dow  = date.weekday % 7;
        final sched = schedMap[dow];
        if (sched == null) continue;

        final s = sched.startTime.split(':');
        final e = sched.endTime.split(':');
        var current = DateTime(date.year, date.month, date.day, int.parse(s[0]), int.parse(s[1]));
        final end   = DateTime(date.year, date.month, date.day, int.parse(e[0]), int.parse(e[1]));

        while (current.add(const Duration(minutes: 30)).compareTo(end) <= 0) {
          final slotEnd = current.add(const Duration(minutes: 30));
          slots.add({
            'doctor_id':  widget.doctor.id,
            'schedule_id': sched.id,
            'slot_date':  DateFormat('yyyy-MM-dd').format(date),
            'start_time': DateFormat('HH:mm:ss').format(current),
            'end_time':   DateFormat('HH:mm:ss').format(slotEnd),
            'status':     'available',
          });
          current = slotEnd;
        }
      }

      if (slots.isNotEmpty) {
        await SupabaseConfig.client.from(Tables.timeSlots).upsert(
          slots, onConflict: 'doctor_id,slot_date,start_time',
        );
      }

      setState(() => _message = 'Successfully generated ${slots.length} session blocks across $_days days!');
      widget.onGenerated();
    } catch (e) {
      setState(() => _message = 'Error context failure: $e');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Generate Time Slots'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Batch generate automated 30-min available booking paths for Dr. ${widget.doctor.name}.',
              style: AppText.bodyMd),
          const SizedBox(height: 20),
          Text('Target Allocation Window:', style: AppText.label),
          const SizedBox(height: 10),
          Row(
            children: [7, 14, 30].map((days) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _days = days),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _days == days ? AppTheme.primary : AppTheme.bgInput,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: _days == days ? AppTheme.primary : AppTheme.border),
                  ),
                  child: Text('$days Days',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                          color: _days == days ? Colors.white : AppTheme.textSecondary)),
                ),
              ),
            )).toList(),
          ),
          if (_message != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _message!.contains('Error') || _message!.contains('No active') ? AppTheme.statusInactive : AppTheme.statusCompleted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_message!,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                      color: _message!.contains('Error') || _message!.contains('No active') ? AppTheme.statusInactiveText : AppTheme.statusCompletedText)),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ElevatedButton(
          onPressed: _loading ? null : _generate,
          child: _loading
              ? const SizedBox(width: 16, height: 16,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Generate'),
        ),
      ],
    );
  }
}