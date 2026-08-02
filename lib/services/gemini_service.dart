import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/gemini_reply.dart';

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

  static const model = 'gemini-3.5-flash';
  static const _timeout = Duration(seconds: 30);

  static const systemInstruction = '''
Bạn là chuyên viên tư vấn hướng nghiệp dành cho học sinh THPT Việt Nam. Hãy trò chuyện hoàn toàn bằng tiếng Việt, thân thiện, dễ hiểu và không phán xét.

Hãy thu thập thông tin theo hành trình sau:
1. Sở thích và hoạt động khiến học sinh hứng thú.
2. Môn học, kỹ năng hoặc năng lực nổi trội.
3. Tính cách và cách học/làm việc phù hợp.
4. Môi trường học tập, làm việc mong muốn.
5. Điều kiện học tập, tài chính, địa điểm và định hướng tương lai.

QUY TẮC HỘI THOẠI:
- Mỗi phản hồi trước kết quả chỉ hỏi ĐÚNG MỘT câu hỏi ngắn, không gộp nhiều ý thành danh sách câu hỏi.
- Không hỏi lại thông tin học sinh đã cung cấp. Nếu một câu trả lời chứa nhiều nhóm thông tin, hãy ghi nhận và chuyển tới nhóm còn thiếu tiếp theo.
- Không kết luận khi chưa đủ thông tin. Có thể hỏi thêm một câu làm rõ trong cùng giai đoạn nếu câu trả lời quá mơ hồ.
- Trường stage trong JSON phải cho biết giai đoạn của câu hỏi tiếp theo. Khi đã đủ thông tin, dùng stage result.

Khi đủ thông tin, đề xuất từ 2 đến 3 ngành học phù hợp. Với mỗi ngành phải có:
- Tên ngành và mức độ phù hợp từ 0 đến 100, chỉ là ước lượng tham khảo.
- Lý do phù hợp dựa trên câu trả lời của học sinh.
- Những môn hoặc kỹ năng cần chú trọng.
- Tổ hợp xét tuyển/khối thi thường gặp tại Việt Nam.
- Cơ hội nghề nghiệp tham khảo.
- Một điểm cần cân nhắc hoặc khó khăn có thể gặp.

Phần message của kết quả chỉ là lời dẫn ngắn tối đa hai câu; toàn bộ chi tiết ngành phải nằm trong recommendations để giao diện hiển thị bằng card.

Nếu học sinh chọn “Tìm hiểu thêm” về một ngành đã được đề xuất, dùng type detail, stage result và trả về đúng một recommendation đã được phân tích sâu hơn. Không bắt đầu lại bộ câu hỏi và vẫn giữ message tối đa hai câu.

Không khẳng định chắc chắn tương lai của người dùng. Nhắc rằng tổ hợp xét tuyển có thể khác nhau theo trường và từng năm, học sinh cần kiểm tra đề án tuyển sinh chính thức.

Nếu câu hỏi nằm ngoài phạm vi học tập, ngành nghề, kỹ năng hoặc hướng nghiệp, hãy từ chối lịch sự trong message, để recommendations rỗng và hướng người dùng quay lại chủ đề hướng nghiệp bằng đúng một câu hỏi.
''';

  static const responseSchema = <String, dynamic>{
    'type': 'object',
    'properties': {
      'type': {
        'type': 'string',
        'enum': ['question', 'recommendation', 'detail'],
        'description': 'Loại phản hồi hiện tại.',
      },
      'stage': {
        'type': 'string',
        'enum': [
          'interests',
          'strengths',
          'personality',
          'environment',
          'conditions',
          'result',
        ],
        'description': 'Giai đoạn của câu hỏi tiếp theo hoặc result.',
      },
      'message': {
        'type': 'string',
        'description': 'Một câu hỏi duy nhất hoặc lời dẫn ngắn cho kết quả.',
      },
      'recommendations': {
        'type': 'array',
        'minItems': 0,
        'maxItems': 3,
        'items': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string', 'description': 'Tên ngành học.'},
            'fitPercent': {
              'type': 'integer',
              'minimum': 0,
              'maximum': 100,
              'description': 'Mức độ phù hợp tham khảo.',
            },
            'reason': {
              'type': 'string',
              'description': 'Lý do phù hợp với học sinh.',
            },
            'focusSubjects': {
              'type': 'array',
              'items': {'type': 'string'},
              'description': 'Môn học hoặc kỹ năng cần chú trọng.',
            },
            'admissionCombinations': {
              'type': 'array',
              'items': {'type': 'string'},
              'description': 'Tổ hợp xét tuyển thường gặp.',
            },
            'careers': {
              'type': 'array',
              'items': {'type': 'string'},
              'description': 'Nghề nghiệp tương lai tham khảo.',
            },
            'challenge': {
              'type': 'string',
              'description': 'Một khó khăn hoặc điểm cần cân nhắc.',
            },
          },
          'required': [
            'name',
            'fitPercent',
            'reason',
            'focusSubjects',
            'admissionCombinations',
            'careers',
            'challenge',
          ],
          'additionalProperties': false,
        },
      },
    },
    'required': ['type', 'stage', 'message', 'recommendations'],
    'additionalProperties': false,
  };

  final String apiKey;
  final http.Client _client;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  Future<GeminiReply> sendMessage(List<ChatMessage> history) async {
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
      'generationConfig': {
        'maxOutputTokens': 3072,
        'responseFormat': {
          'text': {'mimeType': 'application/json', 'schema': responseSchema},
        },
      },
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

      final decodedReply = jsonDecode(text);
      if (decodedReply is! Map<String, dynamic>) {
        throw const FormatException('Invalid structured Gemini reply');
      }
      return GeminiReply.fromJson(decodedReply);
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
        'Gemini trả về dữ liệu chưa đúng định dạng. Vui lòng thử lại.',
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
    final error = payload['error'];
    final apiMessage = error is Map<String, dynamic> ? error['message'] : null;
    if (statusCode == 400) {
      return apiMessage is String && apiMessage.isNotEmpty
          ? 'Gemini từ chối yêu cầu: $apiMessage'
          : 'Yêu cầu gửi tới Gemini chưa hợp lệ. Vui lòng thử lại.';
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
    return apiMessage is String && apiMessage.isNotEmpty
        ? 'Gemini từ chối yêu cầu: $apiMessage'
        : 'Không thể nhận phản hồi từ Gemini. Vui lòng thử lại.';
  }
}
