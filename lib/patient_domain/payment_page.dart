import 'dart:async';
import '../../../../core/supabase_config.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'payment_service.dart';
import 'patient_theme.dart';

class PaymentPage extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final double fee;
  final String scheduleId;
  final DateTime selectedDate;
  final String selectedSlotString;
  final String? slotId;

  const PaymentPage({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.fee,
    required this.scheduleId,
    required this.selectedDate,
    required this.selectedSlotString,
    this.slotId,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String _selectedGateway = 'bkash';
  bool _isProcessing = false;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _txnIdController = TextEditingController();

  final PaymentService _paymentService = PaymentService();

  Timer? _countdownTimer;
  int _secondsRemaining = 300;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        _countdownTimer?.cancel();
        _handleTimeout();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  void _handleTimeout() {
    if (!mounted) return;

    FocusScope.of(context).unfocus();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? PatientTheme.cardDark
            : Colors.white,
        title: const Text('Session Expired', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'Your 5-minute slot holding time has expired. The session slot has been released back into the public availability pool.',
        ),
        actions: [
          TextButton(
            child: const Text('OK', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
          )
        ],
      ),
    );
  }

  String _formatTime(int totalSeconds) {
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _txnIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double serviceCharge = 20.0;
    double totalBill = widget.fee + serviceCharge;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        title: Text('Book Appointment', style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: isDark ? PatientTheme.cardDark : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : const Color(0xFF1E293B), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.amber.shade700,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer_outlined, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Complete payment within: ${_formatTime(_secondsRemaining)}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoBanner(),
                    const SizedBox(height: 24),

                    Text('Select Gateway', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildGatewayCard('bkash', 'bKash', const Color(0xFFDB2777), const Color(0xFFFCE7F3), isDark),
                        const SizedBox(width: 12),
                        _buildGatewayCard('nagad', 'Nagad', const Color(0xFFEA580C), const Color(0xFFFFEDD5), isDark),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildManualPaymentInputs(isDark),
                    const SizedBox(height: 24),
                    Text('Payment Summary', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    _buildSummaryCard(totalBill, serviceCharge, isDark),
                  ],
                ),
              ),
            ),
          ),
          _buildCheckoutFooter(totalBill, isDark),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Booking for: ${widget.doctorName}', style: const TextStyle(color: Color(0xFF0369A1), fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('Time: ${widget.selectedSlotString} on ${DateFormat('MMM dd, yyyy').format(widget.selectedDate)}', style: const TextStyle(color: Color(0xFF0369A1), fontSize: 12)),
      ],
    ),
  );

  Widget _buildGatewayCard(String id, String label, Color accentColor, Color selectedBg, bool isDark) {
    bool isSelected = _selectedGateway == id;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedGateway = id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : (isDark ? PatientTheme.cardDark : Colors.white),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isSelected ? accentColor : (isDark ? Colors.transparent : const Color(0xFFE2E8F0))),
          ),
          child: Column(
            children: [
              Icon(id == 'bkash' ? Icons.account_balance_wallet : Icons.money, color: isSelected ? accentColor : Colors.grey, size: 20),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? accentColor : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManualPaymentInputs(bool isDark) {
    Color fieldBg = isDark ? PatientTheme.cardDark : Colors.white;
    String gatewayName = _selectedGateway == 'bkash' ? 'bKash' : 'Nagad';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Send money to: 017XXXXXXXX ($gatewayName Personal)',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              labelText: 'Your $gatewayName Number',
              labelStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              prefixIcon: const Icon(Icons.phone_android, size: 18, color: Colors.teal),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            validator: (val) => (val == null || val.trim().isEmpty) ? 'Enter your payment mobile number' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _txnIdController,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              labelText: 'Transaction ID (TxnID)',
              labelStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              prefixIcon: const Icon(Icons.receipt_long_rounded, size: 18, color: Colors.teal),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            validator: (val) => (val == null || val.trim().isEmpty) ? 'Enter the Transaction ID' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(double total, double charge, bool isDark) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? PatientTheme.cardDark : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
    ),
    child: Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Consultation Fee', style: TextStyle(color: isDark ? Colors.grey : Colors.black54)), Text('৳${widget.fee.toInt()}', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black))]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Service Charge', style: TextStyle(color: isDark ? Colors.grey : Colors.black54)), Text('৳${charge.toInt()}', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black))]),
        const Divider(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total Bill', style: TextStyle(fontWeight: FontWeight.bold)), Text('৳${total.toInt()}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 16))]),
      ],
    ),
  );

  Widget _buildCheckoutFooter(double total, bool isDark) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? PatientTheme.cardDark : Colors.white,
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))],
    ),
    child: SafeArea(
      child: _isProcessing
          ? const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(color: Colors.teal)))
          : ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.teal,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        onPressed: () async {
          if (!_formKey.currentState!.validate()) return;

          setState(() => _isProcessing = true);

          final user = Supabase.instance.client.auth.currentUser;
          if (user == null) {
            setState(() => _isProcessing = false);
            return;
          }

          final profile = await SupabaseConfig.client
              .from('patients')
              .select('name')
              .eq('id', user.id)
              .maybeSingle();

          final String realName = profile?['name'] ?? 'User';
          final DateTime expiryTime = DateTime.now().add(const Duration(minutes: 5));

          Map<String, dynamic> myBookingData = {
            'patient_id': user.id,
            'doctor_id': widget.doctorId,
            'schedule_id': widget.scheduleId,
            'slot_id': widget.slotId,
            'status': 'pending',
            'amount_paid': total.toInt(),
            'payment_method': _selectedGateway,
            'transaction_id': _txnIdController.text.trim(),
            'patient_phone': _phoneController.text.trim(),
            'created_at': DateTime.now().toIso8601String(),
            'reservation_expires_at': expiryTime.toIso8601String(),
            'patient_name': realName,
          };

          final result = await _paymentService.bookAppointment(myBookingData);

          if (!mounted) return;
          setState(() => _isProcessing = false);

          final bool success = result != null;
          if (success) {
            _countdownTimer?.cancel();
            setState(() => _isProcessing = false);

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Request Sent! Waiting for Admin Approval.'),
                backgroundColor: Colors.orange,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Booking Failed. Please try again.'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: const Text('Submit Booking Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    ),
  );
}