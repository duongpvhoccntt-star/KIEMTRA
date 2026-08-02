import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';

class SupabaseService {
  const SupabaseService(this.client);

  final SupabaseClient client;

  Future<List<Conversation>> listConversations(String userId) async {
    final rows = await client
        .from('conversations')
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false);
    return rows
        .map((row) => Conversation.fromSupabase(row))
        .toList(growable: false);
  }

  Future<List<ChatMessage>> loadMessages(
    String userId,
    String conversationId,
  ) async {
    final rows = await client
        .from('messages')
        .select()
        .eq('user_id', userId)
        .eq('conversation_id', conversationId)
        .order('created_at');
    return rows
        .map((row) => ChatMessage.fromSupabase(row))
        .toList(growable: false);
  }

  Future<Conversation> createConversation(String userId, String title) async {
    final row = await client
        .from('conversations')
        .insert({'user_id': userId, 'title': title})
        .select()
        .single();
    return Conversation.fromSupabase(row);
  }

  Future<void> saveMessage(
    String userId,
    String conversationId,
    ChatMessage message,
  ) async {
    await client.from('messages').insert({
      'conversation_id': conversationId,
      'user_id': userId,
      'role': message.role,
      'content': message.text,
      'metadata': message.toMetadataJson(),
      'created_at': message.timestamp.toUtc().toIso8601String(),
    });
    await client
        .from('conversations')
        .update({'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', conversationId)
        .eq('user_id', userId);
  }

  Future<void> deleteConversation(String userId, String conversationId) async {
    await client
        .from('conversations')
        .delete()
        .eq('id', conversationId)
        .eq('user_id', userId);
  }
}
