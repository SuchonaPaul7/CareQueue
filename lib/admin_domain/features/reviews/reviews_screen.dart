import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/widgets.dart';
import '../dashboard/dashboard_screen.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  List<Review> _reviews = [];
  int _totalCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final res = await SupabaseConfig.client
          .from(Tables.reviews)
          .select('*, doctors(id, name, photo_url, specialities(id, name))')
          .order('created_at', ascending: false)
          .limit(60) as List;

      if (mounted) {
        setState(() {
          _reviews = res.map((e) {
            final safeMap = Map<String, dynamic>.from(e);

            if (safeMap['rating'] != null) {
              safeMap['rating'] = double.tryParse(safeMap['rating'].toString()) ?? 5.0;
            } else {
              safeMap['rating'] = 5.0;
            }

            return Review.fromJson(safeMap);
          }).toList();

          _totalCount = _reviews.length;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching reviews feed timeline roster: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;
        final activeAccent = isDark ? AppTheme.accent : AppTheme.primary;

        return Scaffold(
          backgroundColor: AppTheme.bgPage,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.go('/admin'),
            ),
            title: Text('Patient Feedback Logs', style: AppText.h2.copyWith(fontWeight: FontWeight.bold)),
            backgroundColor: AppTheme.bgPage,
            elevation: 0,
            actions: [
              IconButton(
                onPressed: _load,
                icon: Icon(Icons.refresh_rounded, color: AppTheme.textSecondary, size: 22),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF064E3B) : AppTheme.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isDark ? AppTheme.accent.withOpacity(0.2) : AppTheme.primary.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.analytics_rounded, color: activeAccent, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Total Feedbacks Logged',
                              style: AppText.titleSm.copyWith(color: isDark ? Colors.white : AppTheme.primary),
                            ),
                          ],
                        ),
                        Text(
                          '$_totalCount',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: activeAccent),
                        ),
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
                      child: ShimmerBox(width: double.infinity, height: 120, radius: 16),
                    ),
                  )
                      : _reviews.isEmpty
                      ? const EmptyState(
                    icon: Icons.star_outline_rounded,
                    title: 'No reviews found',
                    subtitle: 'Reviews submitted by patients across profiles will map here.',
                  )
                      : RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      itemCount: _reviews.length,
                      itemBuilder: (_, i) => _ReviewCard(review: _reviews[i], activeAccent: activeAccent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  final Color activeAccent;

  const _ReviewCard({required this.review, required this.activeAccent});

  @override
  Widget build(BuildContext context) {
    final doc = review.doctor;
    final dateStr = review.createdAt != null
        ? DateFormat('MMM d, yyyy').format(review.createdAt!)
        : '';
    final int starCount = review.rating.toInt().clamp(1, 5);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DoctorAvatar(photoUrl: doc?.photoUrl, name: doc?.name ?? 'Hospital', size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc != null ? 'Dr. ${doc.name}' : 'Hospital Management',
                        style: AppText.titleSm.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doc?.speciality?.name ?? 'General Consultation / Management',
                        style: AppText.caption.copyWith(color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                Text(dateStr, style: AppText.caption),
              ],
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Row(
                  children: List.generate(5, (index) => Icon(
                    index < starCount ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 15,
                  )),
                ),
                const SizedBox(width: 6),
                Text(
                  '($starCount.0)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                ),
                if (review.patientName != null && review.patientName!.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Container(width: 4, height: 4, decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.textHint.withOpacity(0.5))),
                  const SizedBox(width: 10),
                  Icon(Icons.person_outline_rounded, size: 13, color: AppTheme.textHint),
                  const SizedBox(width: 4),
                  Text(
                    review.patientName!,
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                  ),
                ],
              ],
            ),

            if (review.comment != null && review.comment!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.bgPage,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border.withOpacity(0.5)),
                ),
                child: Text(
                  '"${review.comment!}"',
                  style: AppText.bodyMd.copyWith(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppTheme.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}