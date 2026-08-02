import 'dart:convert';

import 'package:career_bot/models/chat_message.dart';
import 'package:career_bot/models/consultation_stage.dart';
import 'package:career_bot/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('gửi yêu cầu bằng model Gemini Flash hiện hành', () async {
    String? requestedPath;
    Map<String, dynamic>? requestBody;
    final client = MockClient((request) async {
      requestedPath = request.url.path;
      requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'type': 'question',
                        'stage': 'interests',
                        'message':
                            'Hoạt động nào khiến bạn thấy hứng thú nhất?',
                        'recommendations': <Object>[],
                      }),
                    },
                  ],
                },
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = GeminiService(apiKey: 'test-key', client: client);

    final response = await service.sendMessage([
      ChatMessage(text: 'Xin chào', role: 'user'),
    ]);

    expect(response.message, 'Hoạt động nào khiến bạn thấy hứng thú nhất?');
    expect(response.stage, ConsultationStage.interests);
    expect(response.recommendations, isEmpty);
    expect(requestedPath, endsWith('/models/gemini-3.5-flash:generateContent'));
    final responseMimeType =
        requestBody?['generationConfig']?['responseFormat']?['text']?['mimeType'];
    expect(
      responseMimeType,
      'APPLICATION_JSON',
      reason:
          'Gemini v1beta TextResponseFormat.mimeType chỉ nhận enum '
          'APPLICATION_JSON, không nhận application/json.',
    );
  });
}
