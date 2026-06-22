import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';
import '../dashboard/dashboard_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _slotDuration = 30;
  String _adminName = 'Loading...';
  String _adminEmail = '';

  @override
  void initState() {
    super.initState();
    _loadAdminProfile();
  }

  Future<void> _loadAdminProfile() async {
    try {
      final user = SupabaseConfig.auth.currentUser;
      if (user != null) {
        _adminEmail = user.email ?? '';
        final res = await SupabaseConfig.client
            .from(Tables.admins)
            .select('name')
            .eq('id', user.id)
            .maybeSingle();

        if (!mounted) return;

        if (res != null) {
          setState(() {
            _adminName = res['name'] ?? 'Super Admin';
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading administrator metadata profile records: $e');
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(20),
    ));
  }

  void _editProfile() {
    final ctrl = TextEditingController(text: _adminName == 'Loading...' ? '' : _adminName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        title: Text('Edit Profile', style: AppText.h3.copyWith(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Display Name',
              hint: 'Your name',
              controller: ctrl,
              prefix: Icon(Icons.person_outline, size: 16, color: AppTheme.textHint),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)
            ),
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              try {
                await SupabaseConfig.client
                    .from(Tables.admins)
                    .update({'name': ctrl.text.trim()})
                    .eq('id', SupabaseConfig.auth.currentUser!.id);

                if (ctx.mounted) Navigator.pop(ctx);

                if (!mounted) return;

                setState(() {
                  _adminName = ctrl.text.trim();
                });

                _snack('Profile updated!', AppTheme.success);
              } catch (e) {
                if (!mounted) return;
                _snack('Error: $e', AppTheme.error);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _changeSlotDuration() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        title: Text('Slot Duration', style: AppText.h3.copyWith(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select the length assigned per appointment block.',
              style: AppText.bodyMd.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [15, 20, 30, 45, 60].map((m) {
                final sel = _slotDuration == m;
                return GestureDetector(
                  onTap: () {
                    if (!mounted) return;
                    setState(() => _slotDuration = m);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _snack('Slot duration set to $m minutes', AppTheme.success);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.primary : AppTheme.bgInput,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sel ? AppTheme.primary : AppTheme.border),
                    ),
                    child: Text(
                      '$m min',
                      style: TextStyle(
                        fontSize: 12, // Smaller text
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }

  void _changePassword() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => _ChangePasswordDialog(
        formKey: formKey,
        currentCtrl: currentCtrl,
        newCtrl: newCtrl,
        confirmCtrl: confirmCtrl,
        onSave: () async {
          if (!formKey.currentState!.validate()) return;
          try {
            final email = SupabaseConfig.auth.currentUser?.email ?? '';
            await SupabaseConfig.auth.signInWithPassword(
              email: email,
              password: currentCtrl.text,
            );
            await SupabaseConfig.auth.updateUser(
              UserAttributes(password: newCtrl.text),
            );
            if (ctx.mounted) Navigator.pop(ctx);

            if (!mounted) return;
            _snack('Password changed successfully!', AppTheme.success);
          } on AuthException catch (e) {
            if (!mounted) return;
            _snack(
              e.message.contains('Invalid') ? 'Current password is incorrect' : e.message,
              AppTheme.error,
            );
          } catch (e) {
            if (!mounted) return;
            _snack('Error: $e', AppTheme.error);
          }
        },
      ),
    );
  }

  void _signOut() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        title: Text('Sign Out', style: AppText.h3.copyWith(fontSize: 16)),
        content: Text('Are you sure you want to sign out?', style: AppText.bodyMd.copyWith(fontSize: 13)),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        actions: [

          TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel')
          ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);

              await SupabaseConfig.client.auth.signOut();

              if (!context.mounted) return;

              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.go('/login');
              });
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, _, __) {
          return Scaffold(
            backgroundColor: AppTheme.bgPage,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.go('/admin'),
              ),
              title: Text('Settings', style: AppText.h2.copyWith(fontWeight: FontWeight.bold)),
              elevation: 0,
              backgroundColor: AppTheme.bgPage,
            ),
            body: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _AdminCard(name: _adminName, email: _adminEmail, onEdit: _editProfile),
                const SizedBox(height: 32),

                _SectionLabel('Speciality Management'),
                const SizedBox(height: 12),
                _Tile(
                  icon: Icons.medical_services_outlined,
                  iconColor: AppTheme.primary,
                  label: 'Manage Specialities',
                  subtitle: 'Add, rename, toggle or remove practice specialties',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SpecialitiesPage()),
                  ),
                ),
                const SizedBox(height: 28),

                _SectionLabel('Schedule Settings'),
                const SizedBox(height: 12),
                _Tile(
                  icon: Icons.timer_outlined,
                  iconColor: AppTheme.info,
                  label: 'Slot Duration',
                  subtitle: 'Modify length assigned per appointment block',
                  trailing: _Badge('$_slotDuration min'),
                  onTap: _changeSlotDuration,
                ),
                const SizedBox(height: 28),

                _SectionLabel('Account Security'),
                const SizedBox(height: 12),
                _Tile(
                  icon: Icons.lock_outline_rounded,
                  iconColor: AppTheme.warning,
                  label: 'Change Password',
                  subtitle: 'Update your administrative panel password credential',
                  onTap: _changePassword,
                ),
                const SizedBox(height: 12),
                _Tile(
                  icon: Icons.info_outline_rounded,
                  iconColor: AppTheme.textSecondary,
                  label: 'App Version',
                  subtitle: 'MediAdmin v1.0.0 — Production Build Bundle',
                  onTap: null,
                ),
                const SizedBox(height: 12),
                _Tile(
                  icon: Icons.logout_rounded,
                  iconColor: AppTheme.error,
                  label: 'Sign Out Account',
                  subtitle: 'Log out securely from the management console',
                  labelColor: AppTheme.error,
                  onTap: _signOut,
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        }
    );
  }
}

class SpecialitiesPage extends StatefulWidget {
  const SpecialitiesPage({super.key});

  @override
  State<SpecialitiesPage> createState() => _SpecialitiesPageState();
}

class _SpecialitiesPageState extends State<SpecialitiesPage> {
  final _addCtrl = TextEditingController();
  final _editCtrl = TextEditingController();
  List<Speciality> _list = [];
  bool _loading = true;
  bool _saving = false;
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _addCtrl.dispose();
    _editCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final res = await SupabaseConfig.client
          .from(Tables.specialities)
          .select()
          .order('sort_order');

      if (!mounted) return;

      setState(() {
        _list = (res as List).map((e) => Speciality.fromJson(e)).toList();
      });
    } catch (e) {
      if (!mounted) return;
      _snack('Error loading: $e', AppTheme.error);
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _add() async {
    if (_addCtrl.text.trim().isEmpty) return;
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      await SupabaseConfig.client
          .from(Tables.specialities)
          .insert({'name': _addCtrl.text.trim()});
      _addCtrl.clear();

      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Could not add: $e', AppTheme.error);
    }

    if (!mounted) return;
    setState(() => _saving = false);
  }

  Future<void> _saveEdit(String id) async {
    if (_editCtrl.text.trim().isEmpty) {
      if (!mounted) return;
      setState(() => _editingId = null);
      return;
    }

    try {
      await SupabaseConfig.client
          .from(Tables.specialities)
          .update({'name': _editCtrl.text.trim()})
          .eq('id', id);

      if (!mounted) return;
      setState(() => _editingId = null);
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Error updating: $e', AppTheme.error);
    }
  }

  Future<void> _toggle(Speciality s) async {
    try {
      await SupabaseConfig.client
          .from(Tables.specialities)
          .update({'is_active': !s.isActive})
          .eq('id', s.id);

      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Error toggling status', AppTheme.error);
    }
  }

  Future<void> _delete(Speciality s) async {
    final BuildContext context = this.context;

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        title: Text('Delete Speciality', style: AppText.h3.copyWith(fontSize: 16)),
        content: Text(
          'Delete "${s.name}"?\nDoctors linked to this speciality will lose their speciality tag.',
          style: AppText.bodyMd.copyWith(fontSize: 13),
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      try {
        await SupabaseConfig.client
            .from(Tables.specialities)
            .delete()
            .eq('id', s.id);

        if (!mounted) return;
        await _load();
        _snack('Speciality deleted', AppTheme.success);
      } catch (e) {
        if (!mounted) return;
        _snack('Error deleting: $e', AppTheme.error);
      }
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(20),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(
          title: Text('Manage Specialities', style: AppText.h2.copyWith(fontWeight: FontWeight.bold)),
          elevation: 0
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _addCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(hintText: 'New speciality name...'),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _saving ? null : _add,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
                child: _saving
                    ? const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Add'),
              ),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : _list.isEmpty
                ? const EmptyState(
              icon: Icons.medical_services_outlined,
              title: 'No specialities yet',
              subtitle: 'Add your first one above',
            )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: _list.length,
              itemBuilder: (_, i) {
                final s = _list[i];
                final editing = _editingId == s.id;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: editing ? AppTheme.primary.withOpacity(0.04) : AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: editing ? AppTheme.primary : AppTheme.border,
                      width: editing ? 1.5 : 1,
                    ),
                  ),
                  child: editing
                      ? Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _editCtrl,
                        autofocus: true,
                        style: AppText.titleSm,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                        onSubmitted: (_) => _saveEdit(s.id),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _saveEdit(s.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Save',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        if (!mounted) return;
                        setState(() => _editingId = null);
                      },
                      child: Icon(Icons.close_rounded, size: 20, color: AppTheme.textHint),
                    ),
                  ])
                      : Row(children: [
                    Opacity(
                      opacity: s.isActive ? 1.0 : 0.35,
                      child: const Icon(Icons.medical_services_outlined, size: 18, color: AppTheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.name,
                        style: AppText.titleSm.copyWith(
                          color: s.isActive ? AppTheme.textPrimary : AppTheme.textHint,
                        ),
                      ),
                    ),
                    StatusBadge.forText(s.isActive ? 'active' : 'inactive'),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _toggle(s),
                      child: Tooltip(
                        message: s.isActive ? 'Deactivate' : 'Activate',
                        child: Icon(
                          s.isActive ? Icons.toggle_on_rounded : Icons.toggle_off_rounded,
                          size: 32,
                          color: s.isActive ? AppTheme.primary : AppTheme.textHint,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.info),
                      onPressed: () {
                        _editCtrl.text = s.name;
                        if (!mounted) return;
                        setState(() => _editingId = s.id);
                      },
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.error),
                      onPressed: () => _delete(s),
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                    ),
                  ]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController currentCtrl, newCtrl, confirmCtrl;
  final VoidCallback onSave;

  const _ChangePasswordDialog({
    required this.formKey,
    required this.currentCtrl,
    required this.newCtrl,
    required this.confirmCtrl,
    required this.onSave,
  });

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  bool obscure1 = true, obscure2 = true, obscure3 = true;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      title: Text('Change Password', style: AppText.h3.copyWith(fontSize: 16)),
      content: Form(
        key: widget.formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(
            label: 'Current Password',
            hint: '••••••••',
            controller: widget.currentCtrl,
            obscureText: obscure1,
            suffix: IconButton(
              icon: Icon(obscure1 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18, color: AppTheme.textHint),
              onPressed: () => setState(() => obscure1 = !obscure1),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'New Password',
            hint: '••••••••',
            controller: widget.newCtrl,
            obscureText: obscure2,
            suffix: IconButton(
              icon: Icon(obscure2 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18, color: AppTheme.textHint),
              onPressed: () => setState(() => obscure2 = !obscure2),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Required';
              if (v.length < 6) return 'Min 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Confirm Password',
            hint: '••••••••',
            controller: widget.confirmCtrl,
            obscureText: obscure3,
            suffix: IconButton(
              icon: Icon(obscure3 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18, color: AppTheme.textHint),
              onPressed: () => setState(() => obscure3 = !obscure3),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Required';
              if (v != widget.newCtrl.text) return 'Passwords do not match';
              return null;
            },
          ),
        ]),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)
            ),
            onPressed: widget.onSave,
            child: const Text('Update')
        ),
      ],
    );
  }
}

class _AdminCard extends StatelessWidget {
  final String name;
  final String email;
  final VoidCallback onEdit;
  const _AdminCard({required this.name, required this.email, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: -0.3)),
            const SizedBox(height: 4),
            Text(email,
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 13),
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            const Text('Super Admin Role', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.bold)),
          ]),
        ),
        GestureDetector(
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
          ),
        ),
      ]),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w800,
          color: AppTheme.textHint, letterSpacing: 1.2),
    ),
  );
}

class _Badge extends StatelessWidget {
  final String label;
  const _Badge(this.label);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: AppTheme.primary.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)),
  );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? labelColor;
  final Widget? trailing;

  const _Tile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.labelColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLabelColor = labelColor ?? AppTheme.textPrimary;

    return Material(
      color: AppTheme.bgCard,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(AppTheme.isDark ? 0.2 : 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: AppText.titleSm.copyWith(color: effectiveLabelColor, fontSize: 15)),
                const SizedBox(height: 4),
                Text(subtitle, style: AppText.caption.copyWith(color: AppTheme.textSecondary)),
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? (onTap != null
                ? Icon(Icons.chevron_right_rounded, color: AppTheme.textHint, size: 22)
                : const SizedBox.shrink()),
          ]),
        ),
      ),
    );
  }
}