import 'dart:convert';

import 'career_recommendation.dart';
import 'consultation_stage.dart';

class ChatMessage {
  final int? id;
  final String text;
  final String role;
  final DateTime timestamp;
  final ConsultationStage? stage;
  final List<CareerRecommendation> recommendations;

  ChatMessage({
    this.id,
    required this.text,
    required this.role,
    DateTime? timestamp,
    this.stage,
    this.recommendations = const [],
  }) : timestamp = timestamp ?? DateTime.now();

  bool get isUser => role == 'user';
  bool get hasRecommendations => recommendations.isNotEmpty;

  Map<String, dynamic> toGeminiJson() => {
    'role': role,
    'parts': [
      {'text': _geminiHistoryText()},
    ],
  };

  Map<String, dynamic> toMetadataJson() => {
    if (stage != null) 'stage': stage!.wireName,
    if (recommendations.isNotEmpty)
      'recommendations': recommendations.map((item) => item.toJson()).toList(),
  };

  String _geminiHistoryText() {
    if (isUser || stage == null) return text;
    return jsonEncode({
      'type': hasRecommendations ? 'recommendation' : 'question',
      'stage': stage!.wireName,
      'message': text,
      'recommendations': recommendations.map((item) => item.toJson()).toList(),
    });
  }

  factory ChatMessage.fromSupabase(Map<String, dynamic> json) {
    final rawMetadata = json['metadata'];
    final metadata = rawMetadata is Map<String, dynamic>
        ? rawMetadata
        : <String, dynamic>{};
    final rawRecommendations = metadata['recommendations'];
    return ChatMessage(
      id: json['id'] as int?,
      text: json['content'] as String,
      role: json['role'] as String,
      timestamp: DateTime.parse(json['created_at'] as String).toLocal(),
      stage: metadata['stage'] is String
          ? ConsultationStage.fromWireName(metadata['stage'] as String)
          : null,
      recommendations: rawRecommendations is List
          ? rawRecommendations
                .whereType<Map<String, dynamic>>()
                .map(CareerRecommendation.fromJson)
                .toList()
          : const [],
    );
  }
}
