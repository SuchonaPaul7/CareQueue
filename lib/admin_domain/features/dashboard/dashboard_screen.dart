import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardStats? _stats;
  List<Appointment> _recent = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final db = SupabaseConfig.client;
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final allAppts = await db.from(Tables.appointments).select('status, time_slots!slot_id(slot_date)') as List;
      final doctorsRes = await db.from(Tables.doctors).select('id, status') as List;


      final recentRes = await db
          .from(Tables.appointments)
          .select('*, doctors(*), time_slots(*)')
          .order('created_at', ascending: false)
          .limit(6) as List;

      debugPrint('DEBUG: Recent Bookings fetched ${recentRes.length} items.');

      if (mounted) {
        setState(() {
          _stats = DashboardStats(
            totalDoctors: doctorsRes.length,
            activeDoctors: doctorsRes.where((d) => d['status'] == 'active').length,
            todayAppointments: allAppts.where((a) {
              final slot = a['time_slots'];
              return slot != null && slot['slot_date'] == today;
            }).length,
            pendingAppointments: allAppts.where((a) => a['status'] == 'pending').length,
            completedToday: allAppts.where((a) => a['status'] == 'completed' && a['time_slots'] != null && a['time_slots']['slot_date'] == today).length,
            cancelledToday: allAppts.where((a) => a['status'] == 'cancelled').length,
          );

          _recent = recentRes.map((e) => Appointment.fromJson(e)).toList();
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Dashboard Error: $e');
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, MMM d').format(DateTime.now());

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;
        final activeAccentColor = isDark ? AppTheme.accent : AppTheme.primary;

        return Scaffold(
          backgroundColor: AppTheme.bgPage,
          body: SafeArea(
            child: RefreshIndicator(
              color: AppTheme.primary,
              onRefresh: _load,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                          color: Colors.teal,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'CareQueue',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 25,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      AppTheme.themeModeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
                                      setState(() {});
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () => context.go('/admin/settings'),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.settings_rounded, size: 18, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard',
                                style: AppText.h2.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Mount Adora Hospital',
                                style: TextStyle(
                                  color: activeAccentColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(today, style: AppText.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _error != null
                          ? Text('Error: $_error', style: const TextStyle(color: AppTheme.error))
                          : _loading || _stats == null
                          ? const _StatsShimmer()
                          : _StatsGrid(stats: _stats!, isDark: isDark, onNavigate: context.go),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader(title: 'Quick Actions'),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _QuickAction(
                                icon: Icons.person_add_rounded,
                                label: 'Add Doctor',
                                color: activeAccentColor,
                                onTap: () => context.go('/admin/doctors/add'),
                              ),
                              const SizedBox(width: 10),
                              _QuickAction(
                                icon: Icons.calendar_month_rounded,
                                label: 'Schedule',
                                color: AppTheme.info,
                                onTap: () => context.go('/admin/schedule'),
                              ),
                              const SizedBox(width: 10),
                              _QuickAction(
                                icon: Icons.star_rounded,
                                label: 'Reviews',
                                color: const Color(0xFFF59E0B),
                                onTap: () => context.go('/admin/reviews'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                      child: Row(
                        children: [
                          Text('Recent Bookings', style: AppText.title),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.go('/admin/appointments'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'See all',
                              style: TextStyle(
                                fontSize: 13,
                                color: activeAccentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_loading)
                    const SliverToBoxAdapter(child: _RecentShimmer())
                  else if (_recent.isEmpty)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.event_note_rounded,
                        title: 'No appointments yet',
                        subtitle: 'Recent bookings will appear here',
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                            (_, i) => _AppointmentTile(appointment: _recent[i]),
                        childCount: _recent.length,
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 30)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  final bool isDark;
  final void Function(String) onNavigate;

  const _StatsGrid({required this.stats, required this.isDark, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          Expanded(
            child: StatCard(
              label: "Today's Appointments",
              value: '${stats.todayAppointments}',
              icon: Icons.event_note_rounded,
              color: isDark ? AppTheme.accent : AppTheme.primary,
              onTap: () => onNavigate('/admin/appointments?date=today'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: 'Active Doctors',
              value: '${stats.activeDoctors}',
              icon: Icons.people_alt_rounded,
              color: AppTheme.info,
              subtitle: '${stats.totalDoctors} total',
              onTap: () => onNavigate('/admin/doctors?status=active'),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: StatCard(
              label: 'Pending',
              value: '${stats.pendingAppointments}',
              icon: Icons.schedule_rounded,
              color: AppTheme.warning,
              onTap: () => onNavigate('/admin/appointments?status=pending'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: 'Completed Today',
              value: '${stats.completedToday}',
              icon: Icons.check_circle_outline_rounded,
              color: AppTheme.success,
              onTap: () => onNavigate('/admin/appointments?status=completed'),
            ),
          ),
        ]),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color), textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

class _AppointmentTile extends StatelessWidget {
  final Appointment appointment;
  const _AppointmentTile({required this.appointment});

  @override
  Widget build(BuildContext context) {
    final slot   = appointment.slot;
    final doctor = appointment.doctor;
    final date   = slot != null ? DateFormat('MMM d').format(slot.slotDate) : '—';
    final time   = slot != null ? '${slot.startTime.substring(0, 5)} - ${slot.endTime.substring(0, 5)}' : '—';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (doctor?.id != null) {
                context.go('/admin/doctors/${doctor!.id}');
              }
            },
            child: DoctorAvatar(photoUrl: doctor?.photoUrl, name: doctor?.name ?? 'Dr', size: 42),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doctor?.name ?? 'Unknown Doctor', style: AppText.titleSm, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(doctor?.speciality?.name ?? 'General Consultation', style: AppText.caption),
                const SizedBox(height: 2),
                Text('Patient: ${appointment.patientName}',
                    style: AppText.caption.copyWith(fontWeight: FontWeight.bold, color: AppTheme.primary)),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.calendar_today_rounded, size: 11, color: AppTheme.textHint),
                  const SizedBox(width: 3),
                  Text('$date  $time', style: AppText.caption),
                ]),
              ],
            ),
          ),
          StatusBadge.forText(appointment.status.name),
        ],
      ),
    );
  }
}

class _StatsShimmer extends StatelessWidget {
  const _StatsShimmer();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(children: [Expanded(child: ShimmerBox(width: double.infinity, height: 100.0, radius: 16.0)), const SizedBox(width: 12), Expanded(child: ShimmerBox(width: double.infinity, height: 100.0, radius: 16.0))]),
      const SizedBox(height: 12),
      Row(children: [Expanded(child: ShimmerBox(width: double.infinity, height: 100.0, radius: 16.0)), const SizedBox(width: 12), Expanded(child: ShimmerBox(width: double.infinity, height: 100.0, radius: 16.0))]),
    ],
  );
}

class _RecentShimmer extends StatelessWidget {
  const _RecentShimmer();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Column(
      children: List.generate(3, (_) => const Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ShimmerBox(width: double.infinity, height: 72.0, radius: 14.0),
      )),
    ),
  );
}