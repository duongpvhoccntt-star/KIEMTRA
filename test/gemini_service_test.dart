import 'dart:convert';

import 'package:career_bot/models/chat_message.dart';
import 'package:career_bot/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('gửi yêu cầu bằng model Gemini Flash hiện hành', () async {
    String? requestedPath;
    final client = MockClient((request) async {
      requestedPath = request.url.path;
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Xin chào!'},
                ],
              },
            },
          ],
        }),
        200,
      );
    });
    final service = GeminiService(apiKey: 'test-key', client: client);

    final response = await service.sendMessage([
      ChatMessage(text: 'Xin chào', role: 'user'),
    ]);

    expect(response, 'Xin chào!');
    expect(requestedPath, endsWith('/models/gemini-3.5-flash:generateContent'));
  });
}
