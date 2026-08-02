import 'package:flutter_test/flutter_test.dart';
import 'package:career_bot/models/chat_message.dart';
import 'package:career_bot/models/career_summary.dart';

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
}
