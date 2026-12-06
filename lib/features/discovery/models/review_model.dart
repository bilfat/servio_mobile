/// Verified customer review record with optional official business reply.
class ReviewItemModel {
  const ReviewItemModel({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.orderDateLabel,
    required this.reviewDateLabel,
    this.replyText,
    this.replyAuthor,
    this.targetId,
    this.businessId,
    this.photoKeys = const [],
  });

  final String id;
  final String authorName;
  final int rating;
  final String comment;
  final String orderDateLabel;
  final String reviewDateLabel;
  final String? replyText;
  final String? replyAuthor;
  final String? targetId;
  final String? businessId;
  final List<String> photoKeys;

  bool get hasReply => replyText != null && replyText!.trim().isNotEmpty;
}

/// Aggregated 5-to-1 star distribution summary for service, product, or storefront UI.
class RatingDistributionSummary {
  const RatingDistributionSummary({
    required this.average,
    required this.totalCount,
    required this.starCounts,
  });

  final double average;
  final int totalCount;

  /// Map of star score `5..1` to number of reviews.
  final Map<int, int> starCounts;

  /// Computes a [RatingDistributionSummary] from a list of [ReviewItemModel].
  factory RatingDistributionSummary.fromReviews(List<ReviewItemModel> reviews) {
    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    if (reviews.isEmpty) {
      return RatingDistributionSummary(
        average: 0,
        totalCount: 0,
        starCounts: counts,
      );
    }

    var totalStars = 0;
    for (final review in reviews) {
      final clamped = review.rating.clamp(1, 5);
      counts[clamped] = (counts[clamped] ?? 0) + 1;
      totalStars += clamped;
    }

    return RatingDistributionSummary(
      average: totalStars / reviews.length,
      totalCount: reviews.length,
      starCounts: counts,
    );
  }
}
