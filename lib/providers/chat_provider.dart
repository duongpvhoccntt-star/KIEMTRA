import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message.dart';
import '../services/gemini_service.dart';

class ChatProvider extends ChangeNotifier {
  final List<ChatMessage> _messages = [];
  bool _isSending = false;
  String _apiKey = '';
  GeminiService? _geminiService;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  String get apiKey => _apiKey;

  ChatProvider() {
    _loadApiKey();
    _initWelcomeMessage();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString('gemini_api_key') ?? '';
    _geminiService = GeminiService(apiKey: _apiKey);
    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gemini_api_key', _apiKey);
    _geminiService = GeminiService(apiKey: _apiKey);
    notifyListeners();
  }

  void _initWelcomeMessage() {
    if (_messages.isEmpty) {
      _messages.add(
        ChatMessage(
          text: 'Xin chào! Tôi là **CareerBot** 🤖, chuyên gia tư vấn nghề nghiệp của bạn.\n\nĐể bắt đầu, hãy cho tôi biết: **Sở thích hoặc môn học yêu thích nhất của bạn là gì?**',
          isUser: false,
        ),
      );
    }
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(text: text.trim(), isUser: true);
    _messages.add(userMsg);
    _isSending = true;
    notifyListeners();

    final service = _geminiService ?? GeminiService(apiKey: _apiKey);
    final responseText = await service.sendMessage(text.trim());

    _messages.add(ChatMessage(text: responseText, isUser: false));
    _isSending = false;
    notifyListeners();
  }

  void resetChat() {
    _messages.clear();
    _initWelcomeMessage();
    _geminiService = GeminiService(apiKey: _apiKey);
    notifyListeners();
  }
}
