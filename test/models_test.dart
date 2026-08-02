import 'package:flutter_test/flutter_test.dart';
import 'package:career_bot/models/career_recommendation.dart';
import 'package:career_bot/models/chat_message.dart';
import 'package:career_bot/models/consultation_stage.dart';
import 'package:career_bot/models/career_summary.dart';
import 'package:career_bot/models/gemini_reply.dart';

void main() {
  test('ChatMessage instantiation and properties', () {
    final msg = ChatMessage(
      text: 'Hello',
      role: 'user',
      timestamp: DateTime(2026, 8, 2),
    );
    expect(msg.text, equals('Hello'));
    expect(msg.isUser, isTrue);
    expect(msg.toGeminiJson()['role'], equals('user'));
  });

  test('CareerSummary instantiation and properties', () {
    final summary = CareerSummary(
      topCareers: ['Software Engineer', 'Data Analyst'],
      skillsToDevelop: ['Dart', 'SQL'],
      roadmapSteps: ['Learn Flutter', 'Build Projects'],
    );
    expect(summary.topCareers.length, equals(2));
    expect(summary.skillsToDevelop.first, equals('Dart'));
  });

  test('GeminiReply đọc câu hỏi theo đúng giai đoạn', () {
    final reply = GeminiReply.fromJson({
      'type': 'question',
      'stage': 'strengths',
      'message': 'Môn học nào là thế mạnh của bạn?',
      'recommendations': <Object>[],
    });

    expect(reply.stage, ConsultationStage.strengths);
    expect(reply.recommendations, isEmpty);
  });

  test('metadata thẻ ngành được lưu và đọc lại từ Supabase', () {
    const career = CareerRecommendation(
      name: 'Khoa học máy tính',
      fitPercent: 88,
      reason: 'Phù hợp với thế mạnh Toán và tư duy logic.',
      focusSubjects: ['Toán', 'Tin học'],
      admissionCombinations: ['A00', 'A01'],
      careers: ['Kỹ sư phần mềm'],
      challenge: 'Cần học công nghệ liên tục.',
    );
    final message = ChatMessage(
      text: 'Đây là các ngành phù hợp với bạn.',
      role: 'model',
      stage: ConsultationStage.result,
      recommendations: const [career],
    );

    final restored = ChatMessage.fromSupabase({
      'id': 1,
      'content': message.text,
      'role': 'model',
      'created_at': '2026-08-02T03:30:00.000Z',
      'metadata': message.toMetadataJson(),
    });

    expect(restored.stage, ConsultationStage.result);
    expect(restored.recommendations.single.name, 'Khoa học máy tính');
    expect(restored.recommendations.single.fitPercent, 88);
  });

  test('GeminiReply yêu cầu 2 đến 3 ngành cho kết quả tư vấn', () {
    expect(
      () => GeminiReply.fromJson({
        'type': 'recommendation',
        'stage': 'result',
        'message': 'Kết quả của bạn.',
        'recommendations': <Object>[],
      }),
      throwsFormatException,
    );
  });
}
