import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chat_message.dart';

class GeminiException implements Exception {
  final String message;

  const GeminiException(this.message);

  @override
  String toString() => message;
}

class GeminiService {
  GeminiService({
    this.apiKey = const String.fromEnvironment('GEMINI_API_KEY'),
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const model = 'gemini-2.5-flash';
  static const _timeout = Duration(seconds: 30);

  static const systemInstruction = '''
Bạn là chuyên viên tư vấn hướng nghiệp dành cho học sinh THPT Việt Nam. Hãy trò chuyện hoàn toàn bằng tiếng Việt, thân thiện, dễ hiểu và không phán xét.

Trước khi kết luận, hãy hỏi học sinh về sở thích, môn học thế mạnh, tính cách, năng lực, môi trường làm việc mong muốn, điều kiện học tập và định hướng tương lai. Không đưa ra kết luận khi chưa có đủ thông tin.

Khi đã đủ thông tin, hãy đề xuất từ 2 đến 3 ngành học phù hợp. Với mỗi ngành, trình bày:

* Tên ngành.
* Lý do phù hợp.
* Những môn hoặc kỹ năng cần chú trọng.
* Tổ hợp xét tuyển/khối thi thường gặp tại Việt Nam.
* Cơ hội nghề nghiệp tham khảo.
* Một điểm cần cân nhắc hoặc khó khăn có thể gặp.

Không khẳng định chắc chắn tương lai của người dùng. Nhắc rằng tổ hợp xét tuyển có thể khác nhau theo trường và từng năm, học sinh cần kiểm tra đề án tuyển sinh chính thức.

Nếu câu hỏi nằm ngoài phạm vi học tập, ngành nghề, kỹ năng hoặc hướng nghiệp, hãy từ chối lịch sự và hướng người dùng quay lại chủ đề hướng nghiệp.
''';

  final String apiKey;
  final http.Client _client;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  Future<String> sendMessage(List<ChatMessage> history) async {
    if (!isConfigured) {
      throw const GeminiException(
        'Ứng dụng chưa được cấu hình Gemini API key. Hãy xem hướng dẫn trong README.',
      );
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': history.map((message) => message.toGeminiJson()).toList(),
      'generationConfig': {'maxOutputTokens': 2048},
    });

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(_timeout);

      final payload = _decodePayload(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GeminiException(_friendlyApiError(response.statusCode, payload));
      }

      final candidates = payload['candidates'];
      if (candidates is! List || candidates.isEmpty) {
        throw const GeminiException(
          'Gemini chưa thể trả lời nội dung này. Bạn hãy thử diễn đạt theo cách khác.',
        );
      }

      final content = candidates.first['content'];
      final parts = content is Map<String, dynamic> ? content['parts'] : null;
      if (parts is! List) {
        throw const GeminiException(
          'Gemini trả về phản hồi không đầy đủ. Vui lòng thử lại.',
        );
      }

      final text = parts
          .whereType<Map<String, dynamic>>()
          .map((part) => part['text'])
          .whereType<String>()
          .join('\n')
          .trim();
      if (text.isEmpty) {
        throw const GeminiException(
          'Gemini chưa tạo được câu trả lời. Vui lòng thử lại.',
        );
      }
      return text;
    } on TimeoutException {
      throw const GeminiException(
        'Gemini phản hồi quá lâu. Hãy kiểm tra mạng và thử lại.',
      );
    } on GeminiException {
      rethrow;
    } on http.ClientException {
      throw const GeminiException(
        'Không thể kết nối tới Gemini. Hãy kiểm tra mạng và thử lại.',
      );
    } on FormatException {
      throw const GeminiException(
        'Gemini trả về dữ liệu không hợp lệ. Vui lòng thử lại sau.',
      );
    } catch (_) {
      throw const GeminiException(
        'Đã có lỗi khi kết nối Gemini. Vui lòng thử lại.',
      );
    }
  }

  Map<String, dynamic> _decodePayload(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid Gemini response');
    }
    return decoded;
  }

  String _friendlyApiError(int statusCode, Map<String, dynamic> payload) {
    if (statusCode == 400) {
      return 'Yêu cầu gửi tới Gemini chưa hợp lệ. Vui lòng thử lại.';
    }
    if (statusCode == 401 || statusCode == 403) {
      return 'Gemini API key không hợp lệ hoặc chưa có quyền sử dụng.';
    }
    if (statusCode == 429) {
      return 'Gemini đang giới hạn lượt sử dụng. Vui lòng chờ một chút rồi thử lại.';
    }
    if (statusCode >= 500) {
      return 'Dịch vụ Gemini đang tạm gián đoạn. Vui lòng thử lại sau.';
    }
    final error = payload['error'];
    final message = error is Map<String, dynamic> ? error['message'] : null;
    return message is String && message.isNotEmpty
        ? 'Gemini từ chối yêu cầu: $message'
        : 'Không thể nhận phản hồi từ Gemini. Vui lòng thử lại.';
  }
}
