class Conversation {
  final String id;
  final String title;
  final DateTime updatedAt;

  const Conversation({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  factory Conversation.fromSupabase(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    title: json['title'] as String,
    updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
  );
}
