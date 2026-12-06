/// Media attachment category supported by Smart Discovery AI (`CUST-10`).
enum AiAttachmentType {
  photo,
  videoKeyframe,
  audio,
}

/// Diagnostic urgency tier returned by the AI assistant.
enum AiDiagnosisUrgency {
  high,
  medium,
  routine;

  /// Localized badge label shown on structured diagnosis cards.
  String get label => switch (this) {
        AiDiagnosisUrgency.high => 'TINGGI',
        AiDiagnosisUrgency.medium => 'SEDANG',
        AiDiagnosisUrgency.routine => 'RUTIN',
      };
}

/// Customer feedback vote on an AI response card.
enum AiFeedbackVote {
  up,
  down,
}

/// Message author inside the AI diagnostic conversation.
enum AiChatSender {
  user,
  assistant,
}

/// Simulated photo or extracted video keyframe attachment sent in an AI turn.
class AiAttachmentItem {
  const AiAttachmentItem({
    required this.id,
    required this.name,
    required this.type,
    this.sourceLabel,
  });

  final String id;
  final String name;
  final AiAttachmentType type;
  final String? sourceLabel;
}

/// Structured diagnostic card produced by Smart Discovery AI (`CUST-10`).
class AiStructuredDiagnosis {
  const AiStructuredDiagnosis({
    required this.deviceCategory,
    required this.urgency,
    required this.summary,
    required this.causes,
    required this.solutions,
    this.safetyWarning,
    this.clarifyingQuestion,
    required this.quickReplies,
    required this.recommendedServiceIds,
    required this.recommendedProductIds,
    this.estimatedPriceLabel,
  });

  final String deviceCategory;
  final AiDiagnosisUrgency urgency;
  final String summary;
  final List<String> causes;
  final List<String> solutions;
  final String? safetyWarning;
  final String? clarifyingQuestion;
  final List<String> quickReplies;
  final List<String> recommendedServiceIds;
  final List<String> recommendedProductIds;
  final String? estimatedPriceLabel;
}

/// Single chat message bubble inside the Smart Discovery AI session.
class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.attachments = const [],
    this.diagnosis,
    this.feedbackVote,
  });

  final String id;
  final AiChatSender sender;
  final String text;
  final DateTime timestamp;
  final List<AiAttachmentItem> attachments;
  final AiStructuredDiagnosis? diagnosis;
  final AiFeedbackVote? feedbackVote;

  AiChatMessage copyWith({
    String? id,
    AiChatSender? sender,
    String? text,
    DateTime? timestamp,
    List<AiAttachmentItem>? attachments,
    AiStructuredDiagnosis? diagnosis,
    AiFeedbackVote? feedbackVote,
    bool clearFeedbackVote = false,
  }) {
    return AiChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      attachments: attachments ?? this.attachments,
      diagnosis: diagnosis ?? this.diagnosis,
      feedbackVote: clearFeedbackVote ? null : (feedbackVote ?? this.feedbackVote),
    );
  }
}
