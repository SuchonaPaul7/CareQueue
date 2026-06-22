import 'patient_theme.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'profile_service.dart';
import 'setting_page.dart';
import 'patient_model.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isLoading = true;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _ageController = TextEditingController();
  String _selectedGender = 'Not Provided';
  String _avatarUrl = '';

  List<RefundTransaction> _refundTransactions = [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final data = await _profileService.getProfileData();

    if (data != null && mounted) {
      setState(() {
        _nameController.text = data.name;
        _phoneController.text = data.phone;
        _emailController.text = data.email;
        _addressController.text = data.address;
        _ageController.text = data.age;
        _avatarUrl = data.avatarUrl;
        _selectedGender = data.gender.isNotEmpty ? data.gender : 'Not Provided';
      });
      await _loadRefundLedger();
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRefundLedger() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('appointments')
          .select('*, doctors(*)')
          .eq('patient_id', user.id)
          .eq('status', 'cancelled');

      if (mounted && response != null) {
        final rawList = List<Map<String, dynamic>>.from(response);
        setState(() {
          _refundTransactions = rawList.map((tx) => RefundTransaction.fromMap(tx)).toList();
        });
      }
    } catch (e) {
      debugPrint('Ledger execution error context: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String initialLetter = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()[0].toUpperCase()
        : 'P';

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        title: const Text('My Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.teal,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsPage(
                    currentData: {
                      'name': _nameController.text,
                      'phone': _phoneController.text,
                      'address': _addressController.text,
                      'age': _ageController.text,
                      'gender': _selectedGender,
                    },
                  ),
                ),
              );
              _loadProfile();
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.teal,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.only(bottom: 32, top: 8),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    backgroundImage: _avatarUrl.trim().isNotEmpty
                        ? NetworkImage(_avatarUrl)
                        : null,
                    child: _avatarUrl.trim().isEmpty
                        ? Text(
                      initialLetter,
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.teal),
                    )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _nameController.text.trim().isNotEmpty ? _nameController.text : 'No Name Set',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _emailController.text.trim().isNotEmpty ? _emailController.text : 'No Email Link',
                    style: TextStyle(fontSize: 14, color: Colors.teal.shade100),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personal Information',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoTile(Icons.person_outline, 'Full Name', _nameController.text),
                  _buildInfoTile(Icons.phone_android_outlined, 'Phone Number', _phoneController.text),
                  _buildInfoTile(Icons.email_outlined, 'Email Address', _emailController.text),
                  _buildInfoTile(Icons.location_on_outlined, 'Address', _addressController.text),
                  _buildInfoTile(
                    Icons.cake_outlined,
                    'Age',
                    _ageController.text.trim().isNotEmpty ? '${_ageController.text} Years' : '',
                  ),
                  _buildInfoTile(Icons.wc_outlined, 'Gender', _selectedGender),

                  const SizedBox(height: 24),

                  const Text(
                    'Refunds & Transaction Ledger',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 16),

                  if (_refundTransactions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Center(
                        child: Text(
                          'No refunded balances logged yet.',
                          style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
                        ),
                      ),
                    )
                  else
                    ..._refundTransactions.map((tx) => _buildRefundLedgerTile(
                      icon: Icons.assignment_return_rounded,
                      title: 'Refund: ${tx.doctorName}',
                      subtitle: tx.department,
                      statusText: tx.status,
                      amountText: '+৳${tx.amount}',
                      isDark: isDark,
                    )).toList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? PatientTheme.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.teal, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade500,
                    fontWeight: FontWeight.w500
                )),
                const SizedBox(height: 2),
                Text(
                  value.trim().isNotEmpty ? value : 'Not Provided',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF334155)
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildRefundLedgerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String statusText,
    required String amountText,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? PatientTheme.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.08), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.green.shade600, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(statusText, style: const TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Text(amountText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
        ],
      ),
    );
  }
}