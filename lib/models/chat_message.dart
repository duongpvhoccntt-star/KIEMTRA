class ChatMessage {
  final int? id;
  final String text;
  final String role;
  final DateTime timestamp;

  ChatMessage({
    this.id,
    required this.text,
    required this.role,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  bool get isUser => role == 'user';

  Map<String, dynamic> toGeminiJson() => {
    'role': role,
    'parts': [
      {'text': text},
    ],
  };

  factory ChatMessage.fromSupabase(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as int?,
    text: json['content'] as String,
    role: json['role'] as String,
    timestamp: DateTime.parse(json['created_at'] as String).toLocal(),
  );
}
