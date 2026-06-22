import 'package:flutter/material.dart';
import 'review_service.dart';
import 'patient_theme.dart';

class ReviewPage extends StatefulWidget {
  final bool isDoctorReview;
  final String? doctorId;

  const ReviewPage({
    super.key,
    required this.isDoctorReview,
    this.doctorId,
  });

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> with SingleTickerProviderStateMixin {
  final ReviewService _reviewService = ReviewService();
  final _reviewController = TextEditingController();

  late TabController _tabController;
  List<Map<String, dynamic>> _publicReviews = [];

  double _selectedRating = 5.0;
  bool _isLoadingFeed = true;
  bool _isSubmitting = false;

  bool _canReview = false;
  bool _isCheckingEligibility = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadReviews();
    _checkEligibility();
  }

  Future<void> _checkEligibility() async {
    final eligible = await _reviewService.canPatientReview(
      doctorId: widget.isDoctorReview ? widget.doctorId : null,
    );
    if (mounted) {
      setState(() {
        _canReview = eligible;
        _isCheckingEligibility = false;
      });
    }
  }

  Future<void> _loadReviews() async {
    setState(() => _isLoadingFeed = true);

    final data = widget.isDoctorReview
        ? await _reviewService.getDoctorReviews(widget.doctorId!)
        : await _reviewService.getAllHospitalReviews();

    if (mounted) {
      setState(() {
        _publicReviews = data;
        _isLoadingFeed = false;
      });
    }
  }

  void _submitReview() async {
    final comment = _reviewController.text.trim();
    if (comment.isEmpty) return;

    setState(() => _isSubmitting = true);

    final success = await _reviewService.submitReview(
      doctorId: widget.isDoctorReview ? widget.doctorId : null,
      rating: _selectedRating,
      comment: comment,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you for your feedback!'),
          backgroundColor: Colors.teal,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _reviewController.clear();
      setState(() => _selectedRating = 5.0);
      _loadReviews();
      _tabController.animateTo(0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to log review. Try again.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        title: Text(
          widget.isDoctorReview ? 'Doctor Review' : 'Hospital Service Review',
          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: isDark ? PatientTheme.cardDark : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : const Color(0xFF1E293B), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.teal,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.teal,
          tabs: const [
            Tab(icon: Icon(Icons.rate_review_rounded, size: 18), text: 'Patient Feed'),
            Tab(icon: Icon(Icons.rate_review_outlined, size: 18), text: 'Write Review'),
          ],
        ),
      ),
      body: Center(
        child: Container(
          width: double.infinity,
          child: TabBarView(
            controller: _tabController,
            children: [
              _isLoadingFeed
                  ? const Center(child: CircularProgressIndicator(color: Colors.teal))
                  : _publicReviews.isEmpty
                  ? Center(child: Text('No reviews posted yet.', style: TextStyle(color: Colors.grey, fontSize: 13)))
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _publicReviews.length,
                itemBuilder: (context, idx) {
                  final rev = _publicReviews[idx];
                  final double score = (rev['rating'] as num?)?.toDouble() ?? 5.0;
                  final pName = rev['patient_name'] ?? 'Verified Care User';

                  return Card(
                    elevation: 0,
                    color: isDark ? PatientTheme.cardDark : Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: isDark ? Colors.transparent : const Color(0xFFE2E8F0)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(pName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                              Row(
                                children: List.generate(5, (starIdx) => Icon(
                                  starIdx < score ? Icons.star_rounded : Icons.star_border_rounded,
                                  color: Colors.amber,
                                  size: 14,
                                )),
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rev['comment'] ?? '',
                            style: TextStyle(fontSize: 12, height: 1.4, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              _isCheckingEligibility || _isSubmitting
                  ? const Center(child: CircularProgressIndicator(color: Colors.teal))
                  : SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!_canReview)
                      Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.withOpacity(0.5))
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline_rounded, color: Colors.orange),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.isDoctorReview
                                    ? 'You must complete an appointment with this doctor before writing a review.'
                                    : 'You must complete at least one appointment before writing a hospital review.',
                                style: TextStyle(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            )
                          ],
                        ),
                      ),

                    Text('Rate your experience', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: List.generate(5, (index) {
                        return IconButton(
                          icon: Icon(
                            index < _selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                            color: _canReview ? Colors.amber : Colors.grey.shade400,
                            size: 36,
                          ),
                          onPressed: _canReview ? () => setState(() => _selectedRating = (index + 1).toDouble()) : null,
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    Text('Your Review', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _reviewController,
                      maxLines: 4,
                      enabled: _canReview,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: _canReview ? 'Share your feedback...' : 'Review locked...',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                        fillColor: _canReview ? (isDark ? const Color(0xFF334155) : Colors.white) : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: isDark ? BorderSide.none : const BorderSide(color: Color(0xFFE2E8F0), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: isDark ? BorderSide.none : const BorderSide(color: Color(0xFFE2E8F0), width: 1),
                        ),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          disabledBackgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: _canReview ? _submitReview : null,
                        child: Text(
                            'Submit Review',
                            style: TextStyle(color: _canReview ? Colors.white : Colors.grey.shade500, fontSize: 14, fontWeight: FontWeight.bold)
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _tabController.dispose();
    super.dispose();
  }
}