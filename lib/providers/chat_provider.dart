import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../models/consultation_stage.dart';
import '../models/conversation.dart';
import '../services/gemini_service.dart';
import '../services/supabase_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({GeminiService? geminiService, this._supabaseService})
    : _geminiService = geminiService ?? GeminiService();

  final GeminiService _geminiService;
  final SupabaseService? _supabaseService;
  final List<ChatMessage> _messages = [];
  final List<Conversation> _conversations = [];

  bool _isSending = false;
  bool _isLoadingHistory = false;
  String? _errorMessage;
  String? _userId;
  String? _activeConversationId;
  int _userChangeVersion = 0;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  List<Conversation> get conversations => List.unmodifiable(_conversations);
  bool get isSending => _isSending;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isSignedIn => _userId != null;
  bool get isGeminiConfigured => _geminiService.isConfigured;
  String? get errorMessage => _errorMessage;
  String? get activeConversationId => _activeConversationId;
  ConsultationStage? get currentStage {
    for (final message in _messages.reversed) {
      if (!message.isUser && message.stage != null) return message.stage;
    }
    return null;
  }

  Future<void> setUser(String? userId) async {
    if (_userId == userId) return;
    final previousUserId = _userId;
    final guestMessages = previousUserId == null
        ? List<ChatMessage>.from(_messages)
        : const <ChatMessage>[];
    _userId = userId;
    _activeConversationId = null;
    _conversations.clear();
    final version = ++_userChangeVersion;

    if (userId == null) {
      _messages.clear();
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoadingHistory = true;
    notifyListeners();
    try {
      await _refreshConversations();
      if (version != _userChangeVersion) return;
      if (guestMessages.isNotEmpty) {
        _messages
          ..clear()
          ..addAll(guestMessages);
        await _persistCurrentConversation();
      } else if (_conversations.isNotEmpty) {
        await loadConversation(_conversations.first.id);
      } else {
        _messages.clear();
      }
    } catch (_) {
      _errorMessage =
          'Đã đăng nhập nhưng chưa thể tải lịch sử. Bạn vẫn có thể trò chuyện.';
    } finally {
      if (version == _userChangeVersion) {
        _isLoadingHistory = false;
        notifyListeners();
      }
    }
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    final userMessage = ChatMessage(text: trimmed, role: 'user');
    _messages.add(userMessage);
    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    await _saveIfSignedIn(userMessage);
    await _requestModelReply();
  }

  Future<void> retryLastMessage() async {
    if (_isSending || _messages.isEmpty || !_messages.last.isUser) return;
    _isSending = true;
    _errorMessage = null;
    notifyListeners();
    await _requestModelReply();
  }

  Future<void> _requestModelReply() async {
    try {
      final response = await _geminiService.sendMessage(_messages);
      final modelMessage = ChatMessage(
        text: response.message,
        role: 'model',
        stage: response.stage,
        recommendations: response.recommendations,
      );
      _messages.add(modelMessage);
      await _saveIfSignedIn(modelMessage);
    } on GeminiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Đã có lỗi không mong muốn. Vui lòng thử lại.';
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> _saveIfSignedIn(ChatMessage message) async {
    final userId = _userId;
    final service = _supabaseService;
    if (userId == null || service == null) return;
    try {
      if (_activeConversationId == null) {
        final conversation = await service.createConversation(
          userId,
          _titleFrom(message.text),
        );
        _activeConversationId = conversation.id;
        _conversations.insert(0, conversation);
      }
      await service.saveMessage(userId, _activeConversationId!, message);
      await _refreshConversations();
    } catch (_) {
      _errorMessage =
          'Tin nhắn vẫn hiển thị nhưng chưa thể lưu vào lịch sử Supabase.';
    }
  }

  Future<void> _persistCurrentConversation() async {
    final userId = _userId;
    final service = _supabaseService;
    if (userId == null || service == null || _messages.isEmpty) return;
    final firstUserMessage = _messages.cast<ChatMessage?>().firstWhere(
      (message) => message?.isUser == true,
      orElse: () => _messages.first,
    );
    final conversation = await service.createConversation(
      userId,
      _titleFrom(firstUserMessage?.text ?? 'Cuộc trò chuyện mới'),
    );
    _activeConversationId = conversation.id;
    for (final message in _messages) {
      await service.saveMessage(userId, conversation.id, message);
    }
    await _refreshConversations();
  }

  Future<void> loadConversation(String conversationId) async {
    final userId = _userId;
    final service = _supabaseService;
    if (userId == null || service == null || _isSending) return;
    _isLoadingHistory = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await service.loadMessages(userId, conversationId);
      _messages
        ..clear()
        ..addAll(loaded);
      _activeConversationId = conversationId;
    } catch (_) {
      _errorMessage = 'Không thể tải cuộc trò chuyện này. Vui lòng thử lại.';
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    final userId = _userId;
    final service = _supabaseService;
    if (userId == null || service == null || _isSending) return;
    try {
      await service.deleteConversation(userId, conversationId);
      if (_activeConversationId == conversationId) newChat();
      await _refreshConversations();
    } catch (_) {
      _errorMessage = 'Không thể xóa cuộc trò chuyện. Vui lòng thử lại.';
      notifyListeners();
    }
  }

  void newChat() {
    if (_isSending) return;
    _messages.clear();
    _activeConversationId = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _refreshConversations() async {
    final userId = _userId;
    final service = _supabaseService;
    if (userId == null || service == null) return;
    final rows = await service.listConversations(userId);
    _conversations
      ..clear()
      ..addAll(rows);
  }

  String _titleFrom(String text) {
    final singleLine = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (singleLine.length <= 45) return singleLine;
    return '${singleLine.substring(0, 45)}…';
  }
}
