import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  final String apiKey;
  GenerativeModel? _model;
  ChatSession? _chatSession;

  static const String systemInstruction = '''
Bạn là CareerBot - Chuyên gia tư vấn hướng nghiệp AI thân thiện và giàu kinh nghiệm.
Nhiệm vụ của bạn:
1. Trò chuyện thân thiện với người dùng để tìm hiểu về sở thích, môn học yêu thích, điểm mạnh, và phong cách làm việc của họ.
2. Đặt từng câu hỏi ngắn gọn, một câu hỏi mỗi lần để người dùng dễ trả lời.
3. Sau khoảng 4-5 lượt trao đổi khi đã hiểu rõ người dùng, hãy đưa ra báo cáo tư vấn gồm:
   - Top 3 ngành nghề phù hợp nhất và lý do.
   - Các kỹ năng cần tập trung phát triển.
   - Lộ trình 3-4 bước để bắt đầu định hướng ngành nghề đó.
Giữ văn phong động viên, tích cực, truyền cảm hứng và trình bày rõ ràng với Markdown.
''';

  GeminiService({required this.apiKey}) {
    if (apiKey.isNotEmpty) {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        systemInstruction: Content.system(systemInstruction),
      );
      _chatSession = _model?.startChat();
    }
  }

  Future<String> sendMessage(String text) async {
    if (_chatSession == null) {
      await Future.delayed(const Duration(seconds: 1));
      return 'Xin chào! Tôi là CareerBot. (Vui lòng nhập API Key Gemini trong biểu tượng chìa khóa ở góc phải ứng dụng để trò chuyện trực tiếp với AI).\n\nHãy chia sẻ sở thích hoặc môn học mà bạn yêu thích nhất nhé!';
    }
    try {
      final response = await _chatSession!.sendMessage(Content.text(text));
      return response.text ?? 'Rất tiếc, tôi chưa thể đưa ra câu trả lời lúc này.';
    } catch (e) {
      return 'Đã có lỗi xảy ra khi kết nối với AI Gemini: $e';
    }
  }
}
