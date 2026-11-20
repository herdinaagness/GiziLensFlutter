import 'chat_message.dart';

class ChatSessionModel {
  final String id;
  final String title;
  final String createdAt;
  final String targetProfile;
  final List<ChatMessage> messages;

  ChatSessionModel({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.targetProfile,
    required this.messages,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt,
      'targetProfile': targetProfile,
      'messages': messages.map((m) => m.toJson()).toList(),
    };
  }

  factory ChatSessionModel.fromJson(Map<String, dynamic> json) {
    return ChatSessionModel(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Percakapan Baru',
      createdAt: json['createdAt'] ?? '',
      targetProfile: json['targetProfile'] ?? 'Saya',
      messages: (json['messages'] as List<dynamic>?)
              ?.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  ChatSessionModel copyWith({
    String? id,
    String? title,
    String? createdAt,
    String? targetProfile,
    List<ChatMessage>? messages,
  }) {
    return ChatSessionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      targetProfile: targetProfile ?? this.targetProfile,
      messages: messages ?? this.messages,
    );
  }
}
