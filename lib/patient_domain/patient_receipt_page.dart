import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'patient_theme.dart';
import 'patient_model.dart';

class PatientReceiptPage extends StatefulWidget {
  const PatientReceiptPage({super.key});

  @override
  State<PatientReceiptPage> createState() => _PatientReceiptPageState();
}

class _PatientReceiptPageState extends State<PatientReceiptPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<RefundTransaction> _ledgerItems = [];
  bool _isLoading = true;
  double _totalSpent = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchBillingLedger();
  }

  Future<void> _fetchBillingLedger() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('appointments')
          .select('*, doctors(*, specialities(*)), doctor_schedules(*)')
          .eq('patient_id', user.id)
          .or('status.eq.completed,status.eq.cancelled')
          .order('created_at', ascending: false);

      if (mounted && response != null) {
        final rawData = List<Map<String, dynamic>>.from(response);

        setState(() {
          _ledgerItems = rawData.map((item) => RefundTransaction.fromMap(item)).toList();

          double calculatedSum = 0.0;
          for (var tx in _ledgerItems) {
            calculatedSum += double.tryParse(tx.amount.toString()) ?? 0.0;
          }
          _totalSpent = calculatedSum;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateAndPrintPdf(RefundTransaction tx) async {
    final pdf = pw.Document();
    final formattedDate = DateFormat('MMMM d, yyyy').format(DateTime.now());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('OFFICIAL RECEIPT', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text('Reference: INV-${tx.id.substring(0, 8).toUpperCase()}'),
              pw.Text('Date: $formattedDate'),
              pw.SizedBox(height: 20),
              pw.Text('CLINICAL DESTINATION: Mount Adora Hospital, Sylhet', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text('Practitioner: Dr. ${tx.doctorName}'),
              pw.Text('Department: ${tx.department}'),
              pw.SizedBox(height: 30),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Base Fee:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('${tx.amount} Taka'),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Paid:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('${tx.amount} Taka', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Spacer(),
              pw.Text('Mount Adora Hospital, Sylhet - Official Receipt System', style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  void _openInvoiceDetailsSheet(RefundTransaction tx) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formattedDate = DateFormat('MMMM d, yyyy').format(DateTime.now());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Detailed Invoice', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: tx.status.contains('Refund') ? Colors.amber.withOpacity(0.15) : Colors.green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tx.status.contains('Refund') ? 'REFUNDED' : 'SETTLED',
                    style: TextStyle(color: tx.status.contains('Refund') ? Colors.amber.shade800 : Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                )
              ],
            ),
            const Divider(height: 24),
            Text('TRANSACTION METRICS', style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Text('Statement Date: $formattedDate', style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87)),
            Text('Billing Reference Hash: INV-${tx.id.substring(0, 8).toUpperCase()}', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            const SizedBox(height: 16),
            Text('CLINICAL DESTINATION: Mount Adora Hospital, Sylhet', style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Text('Practitioner: Dr. ${tx.doctorName}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
            Text('Department: ${tx.department}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Standard Token Base Fee:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                Text('${tx.amount} Taka', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Net Balance:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.teal)),
                Text('${tx.amount} Taka', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 18),
                label: const Text('Export Digital Receipt (PDF)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                onPressed: () async {
                  Navigator.pop(context);
                  await _generateAndPrintPdf(tx);
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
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
        title: Text(
          'Receipts & Billing Ledger',
          style: TextStyle(color: isDark ? PatientTheme.textDark : PatientTheme.textLight, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.teal),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark ? [const Color(0xFF1E293B), const Color(0xFF0F172A)] : [Colors.teal, Colors.teal.shade700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ACCUMULATIVE SETTLED BALANCES', style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.6), fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Text('${_totalSpent.toStringAsFixed(0)} Taka', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Invoices Logged: ${_ledgerItems.length}', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500)),
                    Icon(Icons.shield_moon_outlined, size: 16, color: Colors.white.withOpacity(0.5)),
                  ],
                )
              ],
            ),
          ),

          Expanded(
            child: _ledgerItems.isEmpty
                ? Center(child: Text('No settled statement ledger actions located.', style: TextStyle(color: Colors.grey.shade400, fontSize: 13)))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _ledgerItems.length,
              itemBuilder: (context, i) {
                final tx = _ledgerItems[i];
                final isRefund = tx.status.contains('Refund');

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openInvoiceDetailsSheet(tx),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isRefund ? Colors.amber.withOpacity(0.1) : Colors.teal.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isRefund ? Icons.assignment_return_rounded : Icons.receipt_long_rounded,
                              color: isRefund ? Colors.amber.shade700 : Colors.teal,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dr. ${tx.doctorName}',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 2),
                                Text(tx.department, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  isRefund ? 'REFUND SINK SUCCESSED' : 'GATEWAY DEBIT SETTLED',
                                  style: TextStyle(fontSize: 9, color: isRefund ? Colors.amber.shade700 : Colors.green, fontWeight: FontWeight.bold),
                                )
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${tx.amount} Taka',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isRefund ? Colors.amber.shade700 : (isDark ? Colors.white : const Color(0xFF1E293B))),
                              ),
                              const SizedBox(height: 4),
                              Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey.shade400),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}