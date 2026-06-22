import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'profile_service.dart';
import 'login_page.dart';
import 'patient_theme.dart';
import 'appointment_history_page.dart';

class SettingsPage extends StatefulWidget {
  final Map<String, dynamic> currentData;
  const SettingsPage({super.key, required this.currentData});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ProfileService _profileService = ProfileService();
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = false;
  bool _queueNotification = true;
  bool _appUpdateNotification = false;

  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source, imageQuality: 50);
      if (pickedFile == null) return;
      setState(() => _isLoading = true);
      File imageFile = File(pickedFile.path);
      final imageUrl = await _profileService.uploadProfilePicture(imageFile);
      setState(() => _isLoading = false);
      if (imageUrl != null) {
        _showFeatureSnackbar('Profile picture updated successfully!');
      } else {
        _showFeatureSnackbar('Failed to upload image.');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showFeatureSnackbar('Error selecting image.');
    }
  }

  Future<void> _handleLogout() async {
    setState(() => _isLoading = true);

    await _profileService.logout();

    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.go('/login');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: isDark ? PatientTheme.cardDark : Colors.teal,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionHeader('Account Options', isDark),
          _buildSettingTile(
              icon: Icons.add_a_photo_outlined,
              title: 'Change Profile Picture',
              subtitle: 'Update your avatar image',
              onTap: _showImagePickerBottomSheet,
              isDark: isDark),
          _buildSettingTile(
              icon: Icons.edit_note_rounded,
              title: 'Edit Profile Information',
              subtitle: 'Change name, phone, address etc.',
              onTap: _showEditProfileDialog,
              isDark: isDark),
          _buildSettingTile(
              icon: Icons.format_list_bulleted_rounded,
              title: 'Queue History Log',
              subtitle: 'View your completed session tracks',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AppointmentHistoryPage()),
                );
              },
              isDark: isDark),
          const SizedBox(height: 16),
          _buildSectionHeader('Preferences', isDark),
          _buildSettingTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: 'Manage active queue alerts',
              onTap: _showNotificationDialog,
              isDark: isDark),
          _buildSettingTile(
              icon: Icons.lock_outline_rounded,
              title: 'Change Password',
              subtitle: 'Update your account security',
              onTap: _showPrivacySecurityDialog,
              isDark: isDark),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF7F1D1D).withOpacity(0.2) : Colors.red.shade50,
                foregroundColor: isDark ? Colors.red.shade300 : Colors.red.shade700,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: isDark ? Colors.red.shade900.withOpacity(0.4) : Colors.red.shade100)),
              ),
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Log Out Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 12, top: 4),
    child: Text(title,
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
            letterSpacing: 0.5)),
  );

  Widget _buildSettingTile(
      {required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
        required bool isDark}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Colors.teal, size: 20),
        ),
        title: Text(title,
            style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
        onTap: onTap,
      ),
    );
  }

  void _showFeatureSnackbar(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));

  void _showImagePickerBottomSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
        context: context,
        backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Select Profile Picture',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                  const SizedBox(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                        onPressed: () {
                          Navigator.pop(context);
                          _pickAndUploadImage(ImageSource.camera);
                        },
                        icon: const Icon(Icons.camera_alt, color: Colors.white),
                        label: const Text('Camera', style: TextStyle(color: Colors.white))),
                    ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                        onPressed: () {
                          Navigator.pop(context);
                          _pickAndUploadImage(ImageSource.gallery);
                        },
                        icon: const Icon(Icons.photo_library, color: Colors.white),
                        label: const Text('Gallery', style: TextStyle(color: Colors.white))),
                  ])
                ]))));
  }

  void _showNotificationDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
                backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  SwitchListTile(
                      title: const Text('Queue Alerts', style: TextStyle(fontSize: 14)),
                      value: _queueNotification,
                      onChanged: (v) => setDialogState(() => _queueNotification = v)),
                  SwitchListTile(
                      title: const Text('App Updates', style: TextStyle(fontSize: 14)),
                      value: _appUpdateNotification,
                      onChanged: (v) => setDialogState(() => _appUpdateNotification = v)),
                ]),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done', style: TextStyle(color: Colors.teal)))])));
  }

  void _showEditProfileDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameEdit = TextEditingController(text: widget.currentData['name']?.toString());
    final phoneEdit = TextEditingController(text: widget.currentData['phone']?.toString());
    final addressEdit = TextEditingController(text: widget.currentData['address']?.toString());
    final ageEdit = TextEditingController(text: widget.currentData['age']?.toString());
    String selectedGender =
    widget.currentData['gender']?.toString() == 'Not Provided' ? 'Male' : (widget.currentData['gender']?.toString() ?? 'Male');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 20),
                Text('Edit Profile Information',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 24),
                TextField(
                    controller: nameEdit,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: const Icon(Icons.person, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 16),
                TextField(
                    controller: phoneEdit,
                    keyboardType: TextInputType.phone,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: const Icon(Icons.phone, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 16),
                TextField(
                    controller: addressEdit,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                        labelText: 'Address',
                        prefixIcon: const Icon(Icons.location_on, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 16),
                TextField(
                    controller: ageEdit,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                        labelText: 'Age',
                        prefixIcon: const Icon(Icons.cake, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedGender,
                  dropdownColor: isDark ? PatientTheme.cardDark : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                      labelText: 'Gender',
                      prefixIcon: const Icon(Icons.wc, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: ['Male', 'Female', 'Other'].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (newValue) {
                    setModalState(() {
                      selectedGender = newValue!;
                    });
                  },
                ),
                const SizedBox(height: 28),
                Row(children: [
                  Expanded(
                      child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: () async {
                          Navigator.pop(context);
                          setState(() => _isLoading = true);
                          bool success = await _profileService.updateProfileData({
                            'name': nameEdit.text,
                            'phone': phoneEdit.text,
                            'address': addressEdit.text,
                            'age': int.tryParse(ageEdit.text) ?? ageEdit.text,
                            'gender': selectedGender,
                          });
                          setState(() => _isLoading = false);
                          if (success) {
                            _showFeatureSnackbar('Profile updated successfully!');
                          } else {
                            _showFeatureSnackbar('Failed to update profile.');
                          }
                        },
                        child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ))
                ]),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPrivacySecurityDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    bool obscureOld = true;
    bool obscureNew = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Change Password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              TextField(
                controller: oldPasswordController,
                obscureText: obscureOld,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  prefixIcon: const Icon(Icons.lock_open_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: IconButton(
                    icon: Icon(obscureOld ? Icons.visibility_off : Icons.visibility, size: 18),
                    onPressed: () => setDialogState(() => obscureOld = !obscureOld),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newPasswordController,
                obscureText: obscureNew,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: IconButton(
                    icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, size: 18),
                    onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                  ),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
              ),
              onPressed: () async {
                final oldPassword = oldPasswordController.text.trim();
                final newPassword = newPasswordController.text.trim();

                if (oldPassword.isEmpty || newPassword.isEmpty) {
                  _showFeatureSnackbar('Please fill in all fields.');
                  return;
                }

                if (newPassword.length < 6) {
                  _showFeatureSnackbar('New password must be at least 6 characters.');
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final supabase = Supabase.instance.client;
                  final currentUserEmail = supabase.auth.currentUser?.email;

                  if (currentUserEmail == null) {
                    setState(() => _isLoading = false);
                    _showFeatureSnackbar('User session not found.');
                    return;
                  }

                  await supabase.auth.signInWithPassword(
                    email: currentUserEmail,
                    password: oldPassword,
                  );

                  await supabase.auth.updateUser(
                    UserAttributes(password: newPassword),
                  );

                  setState(() => _isLoading = false);
                  _showFeatureSnackbar('Password updated successfully!');
                } catch (e) {
                  setState(() => _isLoading = false);
                  _showFeatureSnackbar('Incorrect current password or update failed.');
                }
              },
              child: const Text('Update', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }
}