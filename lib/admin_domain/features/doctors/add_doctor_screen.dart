import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';
import '../dashboard/dashboard_screen.dart';

class AddDoctorScreen extends StatefulWidget {
  final String? doctorId;
  const AddDoctorScreen({super.key, this.doctorId});

  bool get isEdit => doctorId != null;

  @override
  State<AddDoctorScreen> createState() => _AddDoctorScreenState();
}

class _AddDoctorScreenState extends State<AddDoctorScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  File? _pickedImage;
  String? _existingPhotoUrl;

  final _nameCtrl        = TextEditingController();
  final _bioCtrl         = TextEditingController();
  final _feeCtrl         = TextEditingController();
  final _expCtrl         = TextEditingController();
  final _phoneCtrl       = TextEditingController();
  final _emailCtrl       = TextEditingController();

  List<Speciality> _specialities = [];
  String? _selectedSpecialityId;
  String _selectedGender       = 'male';
  DoctorStatus _selectedStatus = DoctorStatus.active;
  List<DoctorEducation> _education = [];

  @override
  void initState() {
    super.initState();
    _loadSpecialities();
    if (widget.isEdit) _loadDoctor();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _feeCtrl.dispose();
    _expCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSpecialities() async {
    final res = await SupabaseConfig.client
        .from(Tables.specialities)
        .select()
        .eq('is_active', true)
        .order('sort_order') as List;
    setState(() => _specialities = res.map((e) => Speciality.fromJson(e)).toList());
  }

  Future<void> _loadDoctor() async {
    setState(() => _loading = true);
    try {
      final res = await SupabaseConfig.client
          .from(Tables.doctors)
          .select('*, doctor_education(*)')
          .eq('id', widget.doctorId!)
          .single();
      final doctor = Doctor.fromJson(res);
      _nameCtrl.text  = doctor.name;
      _bioCtrl.text   = doctor.bio ?? '';
      _feeCtrl.text   = doctor.fee.toString();
      _expCtrl.text   = (doctor.experienceYears ?? 0).toString();
      _phoneCtrl.text = doctor.phone ?? '';
      _emailCtrl.text = doctor.email ?? '';
      setState(() {
        _selectedSpecialityId = doctor.specialityId;
        _selectedGender      = doctor.gender ?? 'male';
        _selectedStatus      = doctor.status;
        _existingPhotoUrl    = doctor.photoUrl;
        _education           = List.from(doctor.education);
      });
    } catch (e) {
      if (mounted) _showError('Error loading doctor: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  Future<String?> _uploadPhoto(String doctorId) async {
    if (_pickedImage == null) return _existingPhotoUrl;
    final bytes = await _pickedImage!.readAsBytes();
    final ext   = _pickedImage!.path.split('.').last;
    final path  = '$doctorId.$ext';
    await SupabaseConfig.client.storage
        .from(Buckets.doctorPhotos)
        .uploadBinary(path, bytes, fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'));
    return SupabaseConfig.client.storage.from(
        Buckets.doctorPhotos).getPublicUrl(path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final doctorId = widget.doctorId ?? const Uuid().v4();
      final photoUrl = await _uploadPhoto(doctorId);

      final data = {
        'name':             _nameCtrl.text.trim(),
        'bio':              _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
        'fee':              double.parse(_feeCtrl.text),
        'experience_years': int.tryParse(_expCtrl.text),
        'gender':           _selectedGender,
        'phone':            _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'email':            _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'speciality_id':     _selectedSpecialityId,
        'status':           _selectedStatus.name,
        'photo_url':        photoUrl,
      };

      if (widget.isEdit) {
        await SupabaseConfig.client.from(Tables.doctors).update(data).eq('id', doctorId);
        await SupabaseConfig.client.from(Tables.doctorEducation).delete().eq('doctor_id', doctorId);
      } else {
        data['id'] = doctorId;
        await SupabaseConfig.client.from(Tables.doctors).insert(data);
      }

      if (_education.isNotEmpty) {
        final eduData = _education.asMap().entries.map((e) => {
          ...e.value.copyWith().toJson(),
          'doctor_id':  doctorId,
          'sort_order': e.key,
        }).toList();
        await SupabaseConfig.client.from(Tables.doctorEducation).insert(eduData);
      }

      if (mounted) context.go('/admin/doctors/$doctorId');
    } catch (e) {
      if (mounted) _showError('Error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.error),
    );
  }

  void _addEducation() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EducationSheet(
        onAdd: (edu) => setState(() => _education.add(
          DoctorEducation(doctorId: widget.doctorId ?? '', degree: edu.degree, institution: edu.institution, year: edu.year),
        )),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool isDark,
    TextInputType? keyboardType,
    Widget? prefix,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(color: isDark ? Colors.white70 : AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppTheme.textHint),
            prefixIcon: prefix,
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.transparent : AppTheme.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primary, width: 2)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;

        return Scaffold(
          backgroundColor: AppTheme.bgPage,
          appBar: AppBar(
            backgroundColor: isDark ? const Color(0xFF0F172A) : AppTheme.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(widget.isEdit ? 'Edit Doctor' : 'Add Doctor', style: const TextStyle(color: Colors.white)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.go('/admin/doctors'),
            ),
            actions: [
              TextButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ),
          body: _loading && widget.isEdit
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [

                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        Container(
                          width: 100, height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.primary, width: 2),
                          ),
                          child: ClipOval(
                            child: _pickedImage != null
                                ? Image.file(_pickedImage!, fit: BoxFit.cover)
                                : _existingPhotoUrl != null
                                ? Image.network(_existingPhotoUrl!, fit: BoxFit.cover)
                                : Container(
                              color: isDark ? const Color(0xFF1E293B) : AppTheme.bgInput,
                              child: Icon(Icons.person_rounded, size: 44, color: AppTheme.textHint),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0, bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                _SectionLabel(label: 'Basic Information'),
                const SizedBox(height: 12),
                _buildInputField(
                  label: 'Full Name *',
                  hint: 'e.g. Ahmed Rahman',
                  controller: _nameCtrl,
                  isDark: isDark,
                  validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 14),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Speciality *', style: AppText.label.copyWith(color: isDark ? Colors.white70 : AppTheme.textPrimary)),
                    const SizedBox(height: 8),
                    _specialities.isEmpty
                        ? ShimmerBox(width: double.infinity, height: 52)
                        : Builder(builder: (context) {
                      final bool specialtyExists = _specialities.any((s) => s.id == _selectedSpecialityId);
                      final String? safeValue = specialtyExists ? _selectedSpecialityId : null;

                      return DropdownButtonFormField<String>(
                        value: safeValue,
                        hint: Text('Select speciality', style: TextStyle(color: AppTheme.textHint)),
                        dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 15),
                        validator: (v) => v == null ? 'Please select a speciality' : null,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.transparent : AppTheme.border)),
                        ),
                        items: _specialities.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                        onChanged: (v) => setState(() => _selectedSpecialityId = v),
                      );
                    }
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _buildInputField(
                        label: 'Fee per slot (৳) *',
                        hint: '500',
                        controller: _feeCtrl,
                        isDark: isDark,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (double.tryParse(v) == null) return 'Invalid number';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildInputField(
                        label: 'Experience (years)',
                        hint: '5',
                        isDark: isDark,
                        controller: _expCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Text('Gender', style: AppText.label.copyWith(color: isDark ? Colors.white70 : AppTheme.textPrimary)),
                const SizedBox(height: 8),
                Row(
                  children: ['male', 'female', 'other'].map((g) => Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedGender = g),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedGender == g ? AppTheme.primary : (isDark ? const Color(0xFF1E293B) : AppTheme.bgCard),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _selectedGender == g ? AppTheme.primary : (isDark ? Colors.transparent : AppTheme.border)),
                        ),
                        child: Text(
                          g[0].toUpperCase() + g.substring(1),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                              color: _selectedGender == g ? Colors.white : (isDark ? Colors.white70 : AppTheme.textSecondary)),
                        ),
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 18),

                Text('Status', style: AppText.label.copyWith(color: isDark ? Colors.white70 : AppTheme.textPrimary)),
                const SizedBox(height: 8),
                Row(
                  children: DoctorStatus.values.map((s) => Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedStatus = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedStatus == s ? AppTheme.primary : (isDark ? const Color(0xFF1E293B) : AppTheme.bgCard),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _selectedStatus == s ? AppTheme.primary : (isDark ? Colors.transparent : AppTheme.border)),
                        ),
                        child: Text(
                          s.name.replaceAll('_', ' ').split(' ')
                              .map((w) => w[0].toUpperCase() + w.substring(1)).join(' '),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                              color: _selectedStatus == s ? Colors.white : (isDark ? Colors.white70 : AppTheme.textSecondary)),
                        ),
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 24),

                _SectionLabel(label: 'About Doctor'),
                const SizedBox(height: 12),
                _buildInputField(
                  label: 'Bio',
                  hint: 'Brief description of the doctor...',
                  controller: _bioCtrl,
                  isDark: isDark,
                  maxLines: 4,
                ),
                const SizedBox(height: 24),

                _SectionLabel(label: 'Contact Information'),
                const SizedBox(height: 12),
                _buildInputField(
                  label: 'Phone',
                  hint: '+880 1700000000',
                  controller: _phoneCtrl,
                  isDark: isDark,
                  keyboardType: TextInputType.phone,
                  prefix: Icon(Icons.phone_outlined, size: 18, color: AppTheme.textHint),
                ),
                const SizedBox(height: 14),
                _buildInputField(
                  label: 'Email',
                  hint: 'doctor@clinic.com',
                  controller: _emailCtrl,
                  isDark: isDark,
                  keyboardType: TextInputType.emailAddress,
                  prefix: Icon(Icons.email_outlined, size: 18, color: AppTheme.textHint),
                ),
                const SizedBox(height: 24),

                _SectionLabel(label: 'Education History'),
                const SizedBox(height: 12),
                ..._education.asMap().entries.map((entry) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? Colors.transparent : AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school_rounded, size: 20, color: AppTheme.primary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(entry.value.degree, style: AppText.titleSm.copyWith(color: isDark ? Colors.white : Colors.black)),
                          const SizedBox(height: 4),
                          Text('${entry.value.institution}${entry.value.year != null ? ' • ${entry.value.year}' : ''}',
                              style: AppText.caption.copyWith(color: isDark ? Colors.white60 : Colors.black54)),
                        ]),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _education.removeAt(entry.key)),
                        child: const Icon(Icons.remove_circle_outline_rounded, size: 22, color: AppTheme.error),
                      ),
                    ],
                  ),
                )),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Education Entry'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                    foregroundColor: AppTheme.primary,
                  ),
                  onPressed: _addEducation,
                ),
                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : Text(widget.isEdit ? 'Update Doctor Profile' : 'Add Doctor Profile', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.themeModeNotifier.value == ThemeMode.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.primary.withOpacity(0.15) : AppTheme.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: const Border(left: BorderSide(color: AppTheme.primary, width: 4)),
      ),
      child: Text(label, style: AppText.titleSm.copyWith(color: isDark ? Colors.white : AppTheme.primary)),
    );
  }
}

class _EducationSheet extends StatefulWidget {
  final void Function(DoctorEducation) onAdd;
  const _EducationSheet({required this.onAdd});

  @override
  State<_EducationSheet> createState() => _EducationSheetState();
}

class _EducationSheetState extends State<_EducationSheet> {
  final _degreeCtrl      = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _yearCtrl        = TextEditingController();

  @override
  void dispose() {
    _degreeCtrl.dispose();
    _institutionCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  Widget _buildSheetField({required String label, required String hint, required TextEditingController controller, required bool isDark, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(color: isDark ? Colors.white70 : AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppTheme.textHint),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.transparent : AppTheme.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primary, width: 2)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, currentMode, _) {
          final isDark = currentMode == ThemeMode.dark;

          return Container(
            color: AppTheme.bgCard,
            padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('Add Education', style: AppText.h3.copyWith(color: isDark ? Colors.white : Colors.black)),
                  const Spacer(),
                  IconButton(icon: Icon(Icons.close_rounded, color: isDark ? Colors.white : Colors.black), onPressed: () => Navigator.pop(context)),
                ]),
                const SizedBox(height: 20),
                _buildSheetField(label: 'Degree *', hint: 'MBBS, MD, MS, PhD...', controller: _degreeCtrl, isDark: isDark),
                const SizedBox(height: 16),
                _buildSheetField(label: 'Institution *', hint: 'University/College name', controller: _institutionCtrl, isDark: isDark),
                const SizedBox(height: 16),
                _buildSheetField(label: 'Year (optional)', hint: '2015', controller: _yearCtrl, isDark: isDark, keyboardType: TextInputType.number),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity, height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: () {
                      if (_degreeCtrl.text.isEmpty || _institutionCtrl.text.isEmpty) return;
                      widget.onAdd(DoctorEducation(
                        doctorId:    '',
                        degree:      _degreeCtrl.text.trim(),
                        institution: _institutionCtrl.text.trim(),
                        year:        int.tryParse(_yearCtrl.text),
                      ));
                      Navigator.pop(context);
                    },
                    child: const Text('Add Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        }
    );
  }
}