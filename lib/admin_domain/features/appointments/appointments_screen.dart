import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';
import '../../shared/services/payment_service.dart';

class AppointmentsScreen extends StatefulWidget {
  final bool isAdmin;
  final String? initialStatus;
  final String? initialDate;

  const AppointmentsScreen({super.key, this.isAdmin = true, this.initialStatus, this.initialDate});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _all = [];
  String _search = '';
  String? _statusFilter;
  DateTime? _dateFilter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatus ?? 'all';

    if (widget.initialDate == 'today') {
      _dateFilter = DateTime.now();
    }

    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final db = SupabaseConfig.client;

      String queryStr = '*, doctors!doctor_id(name, photo_url, fee, specialities(id, name)), time_slots!slot_id(slot_date, start_time, end_time), patients:patient_id(id, name, phone)';

      var query = db.from(Tables.appointments).select(queryStr);

      if (!widget.isAdmin) {
        final currentPatientId = db.auth.currentUser?.id;
        if (currentPatientId != null) {
          query = query.eq('patient_id', currentPatientId);
        }
      }

      final res = await query.order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _all = List<Map<String, dynamic>>.from(res);
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint("Appointments Load Error: $e");
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectFilterDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dateFilter ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppTheme.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dateFilter = picked);
    }
  }

  Future<void> _updateAppointmentStatus(String appointmentId, String newStatus, String successMessage, {String? transactionId}) async {
    setState(() => _loading = true);

    try {
      if (transactionId != null && transactionId.isNotEmpty && newStatus == 'cancelled') {
        final bool refundSuccess = await PaymentService.processRefund(transactionId);

        if (!refundSuccess) {
          throw Exception('Payment Gateway rejected the refund request.');
        }
      }

      await SupabaseConfig.client
          .from(Tables.appointments)
          .update({'status': newStatus})
          .eq('id', appointmentId);

      if (mounted) {
        await _load();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: (newStatus == 'cancelled' || newStatus == 'no_show') ? Colors.red : (newStatus == 'completed' ? Colors.green : AppTheme.primary),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filtered {
    return _all.where((appt) {
      final statusStr = appt['status']?.toString().toLowerCase() ?? '';

      if (_statusFilter != null && _statusFilter != 'all') {
        if (statusStr != _statusFilter!.toLowerCase()) return false;
      }
      if (_dateFilter != null) {
        final slot = appt['time_slots'] as Map<String, dynamic>?;
        if (slot == null || slot['slot_date'] == null) return false;
        final dStr = slot['slot_date'].toString();
        final fStr = DateFormat('yyyy-MM-dd').format(_dateFilter!);
        if (dStr != fStr) return false;
      }
      if (_search.trim().isNotEmpty) {
        final s = _search.toLowerCase();
        final doctorName = (appt['doctors']?['name'] ?? '').toString().toLowerCase();
        final doctorSpec = (appt['doctors']?['specialities']?['name'] ?? '').toString().toLowerCase();
        final patientName = (appt['patients']?['name'] ?? appt['patients']?['full_name'] ?? '').toString().toLowerCase();
        final txId = (appt['transaction_id'] ?? '').toString().toLowerCase();

        if (!doctorName.contains(s) && !patientName.contains(s) && !txId.contains(s) && !doctorSpec.contains(s)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilters(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filtered.isEmpty
                  ? const EmptyState(
                icon: Icons.event_busy,
                title: 'No appointments found',
                subtitle: 'Try adjusting your filters',
              )
                  : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: _filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) => _buildAppointmentCard(_filtered[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.isAdmin ? 'Appointments' : 'My Appointments',
            style: AppText.h2,
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.bgInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _search = v),
                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: widget.isAdmin ? 'Search patient, doctor, specialty or TxID...' : 'Search doctors or specialty',
                      hintStyle: AppText.bodyMd.copyWith(color: AppTheme.textHint),
                      prefixIcon: Icon(Icons.search, color: AppTheme.textHint, size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => _selectFilterDate(context),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _dateFilter != null ? AppTheme.primary.withOpacity(0.1) : AppTheme.bgInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _dateFilter != null ? AppTheme.primary : AppTheme.border),
                  ),
                  child: Icon(
                      Icons.calendar_month,
                      color: _dateFilter != null ? AppTheme.primary : AppTheme.textHint,
                      size: 20
                  ),
                ),
              ),
              if (_dateFilter != null) ...[
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => setState(() => _dateFilter = null),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.close, color: Colors.red, size: 20),
                  ),
                ),
              ]
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Pending', 'pending'),
                const SizedBox(width: 8),
                _buildFilterChip('Confirmed', 'confirmed'),
                const SizedBox(width: 8),
                _buildFilterChip('Completed', 'completed'),
                const SizedBox(width: 8),
                _buildFilterChip('Cancelled', 'cancelled'),
                const SizedBox(width: 8),
                _buildFilterChip('No Show', 'no_show'),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = (_statusFilter ?? 'all') == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppTheme.primary : AppTheme.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textHint,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String statusStr) {
    if (statusStr == 'cancelled') {
      return StatusBadge(label: 'Cancelled', bg: Colors.red.withOpacity(0.1), textColor: Colors.red);
    } else if (statusStr == 'no_show') {
      return StatusBadge(label: 'No Show', bg: Colors.orange.withOpacity(0.1), textColor: Colors.orange);
    } else {
      return StatusBadge.forText(statusStr);
    }
  }

  Widget _buildAppointmentCard(Map<String, dynamic> appt) {
    final doctor = appt['doctors'] as Map<String, dynamic>?;
    final slot = appt['time_slots'] as Map<String, dynamic>?;
    final patient = appt['patients'] as Map<String, dynamic>?;

    final statusStr = appt['status']?.toString().toLowerCase() ?? 'pending';
    final isPending = statusStr == 'pending';
    final isConfirmed = statusStr == 'confirmed';

    final date = slot != null && slot['slot_date'] != null
        ? DateFormat('MMM d, yyyy').format(DateTime.parse(slot['slot_date']))
        : 'Unknown Date';

    final time = slot != null && slot['start_time'] != null && slot['end_time'] != null
        ? '${slot['start_time'].toString().substring(0, 5)} - ${slot['end_time'].toString().substring(0, 5)}'
        : 'Unknown Time';

    final amountPaid = appt['amount_paid']?.toString() ?? doctor?['fee']?.toString() ?? '0';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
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
          Row(
            children: [
              DoctorAvatar(photoUrl: doctor?['photo_url'], name: doctor?['name'] ?? 'Dr', size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doctor?['name'] ?? 'Unknown Doctor', style: AppText.titleSm),
                    const SizedBox(height: 2),
                    Text(doctor?['specialities']?['name'] ?? 'General', style: AppText.caption),
                  ],
                ),
              ),
              _buildStatusBadge(statusStr),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              _InfoCol(icon: Icons.calendar_today, label: 'Date', value: date),
              Container(width: 1, height: 30, color: AppTheme.border),
              const SizedBox(width: 12),
              _InfoCol(icon: Icons.access_time, label: 'Time', value: time),
            ],
          ),

          if (widget.isAdmin) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1),
            ),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bgInput.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Patient Name:', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                      Text(patient?['name'] ?? patient?['full_name'] ?? 'Unknown', style: AppText.titleSm.copyWith(fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Phone Number:', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                      Text(patient?['phone'] ?? 'N/A', style: AppText.titleSm.copyWith(fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Transaction ID:', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                      Text(
                        appt['transaction_id'] ?? 'Awaiting Payment',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: appt['transaction_id'] != null ? Colors.orange : AppTheme.textHint
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Amount Paid:', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                      Text('৳$amountPaid', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.isDark ? Colors.tealAccent : Colors.teal)),
                    ],
                  ),
                ],
              ),
            ),

            if (isPending) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionBtn(
                      label: 'Reject',
                      color: Colors.red,
                      icon: Icons.close,
                      onTap: () => _updateAppointmentStatus(appt['id'].toString(), 'cancelled', 'Appointment Rejected.'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionBtn(
                      label: 'Verify & Confirm',
                      color: Colors.green,
                      icon: Icons.check,
                      onTap: () => _updateAppointmentStatus(appt['id'].toString(), 'confirmed', 'Payment Approved!'),
                    ),
                  ),
                ],
              )
            ] else if (isConfirmed) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionBtn(
                      label: 'Cancel & Refund',
                      color: Colors.red,
                      icon: Icons.money_off,
                      onTap: () => _updateAppointmentStatus(
                        appt['id'].toString(),
                        'cancelled',
                        'Cancelled. Refund Processed Successfully.',
                        transactionId: appt['transaction_id']?.toString(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ActionBtn(
                      label: 'Patient No Show',
                      color: Colors.orange,
                      icon: Icons.person_off,
                      onTap: () => _updateAppointmentStatus(appt['id'].toString(), 'no_show', 'Marked as No Show.'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionBtn(
                      label: 'Mark Completed',
                      color: Colors.teal,
                      icon: Icons.done_all,
                      onTap: () => _updateAppointmentStatus(appt['id'].toString(), 'completed', 'Appointment Marked as Completed!'),
                    ),
                  ),
                ],
              )
            ]
          ]
        ],
      ),
    );
  }
}

class _InfoCol extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoCol({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 12, color: AppTheme.textHint),
            const SizedBox(width: 4),
            Text(label, style: AppText.caption.copyWith(fontSize: 11)),
          ]),
          const SizedBox(height: 3),
          Text(value, style: AppText.titleSm.copyWith(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.color, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}