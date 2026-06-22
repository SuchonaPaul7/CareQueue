import 'package:flutter/material.dart';
import '../../core/theme.dart';

class StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(AppTheme.isDark ? 0.2 : 0.02),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const Spacer(),
                if (subtitle != null)
                  Text(subtitle!, style: AppText.caption.copyWith(color: AppTheme.success, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: AppText.h2.copyWith(fontSize: 24, letterSpacing: -0.5)),
            const SizedBox(height: 2),
            Text(label, style: AppText.caption.copyWith(color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color bg, textColor;

  const StatusBadge({super.key, required this.label, required this.bg, required this.textColor});

  factory StatusBadge.active()    => StatusBadge(label: 'Active',    bg: AppTheme.statusActive,    textColor: AppTheme.statusActiveText);
  factory StatusBadge.inactive()  => StatusBadge(label: 'Inactive',  bg: AppTheme.statusInactive,  textColor: AppTheme.statusInactiveText);
  factory StatusBadge.pending()   => StatusBadge(label: 'Pending',   bg: AppTheme.statusPending,   textColor: AppTheme.statusPendingText);
  factory StatusBadge.completed() => StatusBadge(label: 'Completed', bg: AppTheme.statusCompleted, textColor: AppTheme.statusCompletedText);

  factory StatusBadge.available() => StatusBadge(label: 'Available', bg: AppTheme.statusCompleted, textColor: AppTheme.statusCompletedText);

  factory StatusBadge.forText(String text) => switch (text.toLowerCase()) {
    'active'    => StatusBadge.active(),
    'inactive'  => StatusBadge.inactive(),
    'pending'   => StatusBadge.pending(),
    'completed' || 'approved' => StatusBadge.completed(),
    'confirmed' || 'booked'   => StatusBadge(label: 'Confirmed', bg: AppTheme.info.withOpacity(0.12), textColor: AppTheme.info),
    'cancelled' || 'blocked' || 'hidden' => StatusBadge.inactive(),

    'available' => StatusBadge.available(),
    _           => StatusBadge(label: text, bg: AppTheme.bgInput, textColor: AppTheme.textSecondary),
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor)),
  );
}


class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final bool showNumber;

  const StarRating({super.key, required this.rating, this.size = 16, this.showNumber = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) => Icon(
          i < rating.floor() ? Icons.star_rounded
              : i < rating   ? Icons.star_half_rounded
              :                Icons.star_outline_rounded,
          color: i < rating ? const Color(0xFFFBBF24) : AppTheme.textHint,
          size: size,
        )),
        if (showNumber) ...[
          const SizedBox(width: 6),
          Text(
              rating.toStringAsFixed(1),
              style: TextStyle(fontSize: size - 2, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)
          ),
        ],
      ],
    );
  }
}

class DoctorAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double size;

  const DoctorAvatar({super.key, this.photoUrl, required this.name, this.size = 48});

  String get _initials {
    final parts = name.trim().split(' ');
    return parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : name.substring(0, name.length > 1 ? 2 : 1).toUpperCase();
  }

  Widget _initialsWidget() => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppTheme.primary, AppTheme.primary.withOpacity(0.7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * 0.4),
    ),
    child: Center(
      child: Text(
          _initials,
          style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: Colors.white)
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (photoUrl == null || photoUrl!.isEmpty) return _initialsWidget();
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.4),
      child: Image.network(
          photoUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initialsWidget()
      ),
    );
  }
}


class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(title, style: AppText.title.copyWith(fontSize: 17, letterSpacing: -0.2)),
      const Spacer(),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
          child: Text(
              action!,
              style: const TextStyle(fontSize: 13, color: AppTheme.primary, fontWeight: FontWeight.bold)
          ),
        ),
    ],
  );
}


class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final Widget? prefix, suffix;
  final bool obscureText, readOnly;
  final void Function(String)? onChanged;
  final VoidCallback? onTap;

  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.label),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: maxLines,
        obscureText: obscureText,
        onChanged: onChanged,
        readOnly: readOnly,
        onTap: onTap,
        style: TextStyle(color: AppTheme.textPrimary, fontSize: 15),
        decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefix,
            suffixIcon: suffix,
            hintStyle: TextStyle(color: AppTheme.textHint.withOpacity(0.7), fontSize: 14)
        ),
      ),
    ],
  );
}


class ShimmerBox extends StatefulWidget {
  final double width, height;
  final double radius;

  const ShimmerBox({super.key, required this.width, required this.height, this.radius = 12.0});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  late final Animation<double> _anim =
  Tween<double>(begin: -1.5, end: 2.5).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic));

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Container(
      width: widget.width, height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: LinearGradient(
          stops: [_anim.value - 0.4, _anim.value, _anim.value + 0.4],
          colors: [
            AppTheme.bgInput,
            AppTheme.border.withOpacity(AppTheme.isDark ? 0.4 : 0.8),
            AppTheme.bgInput
          ],
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle, actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                color: AppTheme.bgInput.withOpacity(0.5),
                shape: BoxShape.circle
            ),
            child: Icon(icon, size: 38, color: AppTheme.textHint),
          ),
          const SizedBox(height: 20),
          Text(title, style: AppText.title.copyWith(fontSize: 17), textAlign: TextAlign.center),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: AppText.bodyMd, textAlign: TextAlign.center),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}