import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';

class DoctorListScreen extends StatefulWidget {
  final String? initialStatus;

  const DoctorListScreen({super.key, this.initialStatus});

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  final _searchCtrl = TextEditingController();
  List<Doctor> _all = [];
  Map<String, String> _doctorDaysMap = {};
  String _search = '';
  String? _statusFilter;
  bool _loading = true;

  static const _shortDayNames = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatus;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      var query = SupabaseConfig.client
          .from(Tables.doctors)
          .select('*, specialities(*), doctor_education(*)');

      if (_statusFilter != null) query = query.eq('status', _statusFilter!);

      final res = await query.order('name') as List;
      final doctorsList = res.map((e) => Doctor.fromJson(e)).toList();

      final schedRes = await SupabaseConfig.client
          .from(Tables.doctorSchedules)
          .select('*')
          .eq('is_active', true) as List;

      final allSchedules = schedRes.map((e) => DoctorSchedule.fromJson(e)).toList();

      final Map<String, String> daysMap = {};
      for (var doc in doctorsList) {
        final docId = doc.id.toString();
        final docScheds = allSchedules.where((s) => s.doctorId == docId).toList();
        daysMap[docId] = _formatActiveDaysShort(docScheds);
      }

      if (mounted) {
        setState(() {
          _all = doctorsList;
          _doctorDaysMap = daysMap;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Doctor> get _filtered {
    if (_search.isEmpty) return _all;
    return _all.where((d) =>
    d.name.toLowerCase().contains(_search) ||
        (d.speciality?.name.toLowerCase().contains(_search) ?? false)).toList();
  }

  void _setFilter(String? filter) {
    setState(() => _statusFilter = filter);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final doctors = _filtered;

    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Doctors', style: AppText.h2.copyWith(fontWeight: FontWeight.bold)),
                  GestureDetector(
                    onTap: () => context.go('/admin/doctors/add'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.add_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 4),
                          Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search by name or speciality...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppTheme.textHint),
                  suffixIcon: _search.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    },
                  )
                      : null,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 0, 12),
              child: SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _Chip(label: 'All',      selected: _statusFilter == null,        onTap: () => _setFilter(null)),
                    const SizedBox(width: 8),
                    _Chip(label: 'Active',   selected: _statusFilter == 'active',    onTap: () => _setFilter('active')),
                    const SizedBox(width: 8),
                    _Chip(label: 'Inactive', selected: _statusFilter == 'inactive',  onTap: () => _setFilter('inactive')),
                    const SizedBox(width: 8),
                    _Chip(label: 'On Leave', selected: _statusFilter == 'on_leave',  onTap: () => _setFilter('on_leave')),
                    const SizedBox(width: 20),
                  ],
                ),
              ),
            ),

            Expanded(
              child: _loading
                  ? ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: 4,
                itemBuilder: (_, __) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ShimmerBox(width: double.infinity, height: 88, radius: 14),
                ),
              )
                  : doctors.isEmpty
                  ? EmptyState(
                icon: Icons.people_alt_outlined,
                title: 'No doctors found',
                subtitle: 'Add your first doctor to get started',
                actionLabel: 'Add Doctor',
                onAction: () => context.go('/admin/doctors/add'),
              )
                  : RefreshIndicator(
                color: AppTheme.primary,
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: doctors.length,
                  itemBuilder: (_, i) => _DoctorCard(
                    doctor: doctors[i],
                    availableDays: _doctorDaysMap[doctors[i].id] ?? 'N/A',
                    onTap: () => context.go('/admin/doctors/${doctors[i].id}'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.primary : AppTheme.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final String availableDays;
  final VoidCallback onTap;

  const _DoctorCard({
    required this.doctor,
    required this.availableDays,
    required this.onTap
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            DoctorAvatar(photoUrl: doctor.photoUrl, name: doctor.name, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(doctor.name, style: AppText.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      StatusBadge.forText(doctor.status.name.replaceAll('_', ' ')),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (doctor.speciality != null)
                    Text(doctor.speciality!.name, style: AppText.bodyMd.copyWith(fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _InfoPill(icon: Icons.calendar_month_rounded,  label: availableDays),
                      const SizedBox(width: 8),
                      _InfoPill(icon: null,  label: '৳${doctor.fee.toStringAsFixed(0)}/slot'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: AppTheme.textHint),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  const _InfoPill({this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.themeModeNotifier.value == ThemeMode.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.bgInput : AppTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? Colors.transparent : AppTheme.primary.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: isDark ? AppTheme.textSecondary : AppTheme.primary),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.textSecondary : AppTheme.primary
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}