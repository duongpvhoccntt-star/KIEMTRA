import 'career_recommendation.dart';
import 'consultation_stage.dart';

class GeminiReply {
  const GeminiReply({
    required this.message,
    required this.stage,
    this.recommendations = const [],
  });

  final String message;
  final ConsultationStage stage;
  final List<CareerRecommendation> recommendations;

  bool get isRecommendation => recommendations.isNotEmpty;

  factory GeminiReply.fromJson(Map<String, dynamic> json) {
    final message = (json['message'] as String? ?? '').trim();
    if (message.isEmpty) {
      throw const FormatException('Gemini response message is empty');
    }

    final type = json['type'] as String? ?? 'question';
    final stage = ConsultationStage.fromWireName(
      json['stage'] as String? ?? 'interests',
    );
    final rawRecommendations = json['recommendations'];
    final recommendations = rawRecommendations is List
        ? rawRecommendations
              .whereType<Map<String, dynamic>>()
              .map(CareerRecommendation.fromJson)
              .where((item) => item.name.isNotEmpty)
              .toList()
        : <CareerRecommendation>[];

    if (type == 'recommendation' &&
        (recommendations.length < 2 || recommendations.length > 3)) {
      throw const FormatException(
        'Recommendation response must contain 2 or 3 careers',
      );
    }
    if (type == 'detail' && recommendations.length != 1) {
      throw const FormatException(
        'Detail response must contain exactly one career',
      );
    }

    final hasStructuredCards = type == 'recommendation' || type == 'detail';

    return GeminiReply(
      message: message,
      stage: hasStructuredCards ? ConsultationStage.result : stage,
      recommendations: hasStructuredCards ? recommendations : const [],
    );
  }
}
