import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../models/chat_message.dart';
import '../models/chat_session_model.dart';

class ChatbotState {
  final List<ChatSessionModel> sessions;
  final String activeSessionId;
  final bool isLoading;
  final String currentProfile;

  ChatbotState({
    required this.sessions,
    required this.activeSessionId,
    this.isLoading = false,
    this.currentProfile = 'Saya',
  });

  ChatSessionModel? get activeSession {
    return sessions.firstWhereOrNull((s) => s.id == activeSessionId);
  }

  List<ChatMessage> get messages {
    return activeSession?.messages ?? [];
  }

  ChatbotState copyWith({
    List<ChatSessionModel>? sessions,
    String? activeSessionId,
    bool? isLoading,
    String? currentProfile,
  }) {
    return ChatbotState(
      sessions: sessions ?? this.sessions,
      activeSessionId: activeSessionId ?? this.activeSessionId,
      isLoading: isLoading ?? this.isLoading,
      currentProfile: currentProfile ?? this.currentProfile,
    );
  }
}

final chatbotProvider = StateNotifierProvider<ChatbotNotifier, ChatbotState>((ref) {
  return ChatbotNotifier();
});

class ChatbotNotifier extends StateNotifier<ChatbotState> {
  ChatbotNotifier()
      : super(ChatbotState(
          sessions: [],
          activeSessionId: '',
        )) {
    AppLogger.info('ChatbotNotifier', 'Initialized Multi-Session');
    _loadSessions();
  }

  static const String _sessionsKey = 'gizilens_chat_sessions_v2';
  static const String _legacyHistoryKey = 'chat_history_v1';

  Future<void> _loadSessions() async {
    AppLogger.action('ChatbotNotifier', 'Load chat sessions');
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsJson = prefs.getString(_sessionsKey);

      if (sessionsJson != null) {
        final List<dynamic> decoded = jsonDecode(sessionsJson);
        final sessions = decoded.map((s) => ChatSessionModel.fromJson(s as Map<String, dynamic>)).toList();

        if (sessions.isNotEmpty) {
          state = state.copyWith(
            sessions: sessions,
            activeSessionId: sessions.first.id,
            currentProfile: sessions.first.targetProfile,
          );
          AppLogger.success('ChatbotNotifier', 'Sessions loaded', data: {'count': sessions.length});
          return;
        }
      }

      // Check legacy history migration
      final legacyJson = prefs.getString(_legacyHistoryKey);
      if (legacyJson != null) {
        final List<dynamic> decodedLegacy = jsonDecode(legacyJson);
        final legacyMessages = decodedLegacy.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>)).toList();
        final initialSession = ChatSessionModel(
          id: 'session_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Konsultasi Sebelumnya',
          createdAt: DateFormat('d MMM, HH:mm', 'id').format(DateTime.now()),
          targetProfile: 'Saya',
          messages: legacyMessages,
        );
        state = state.copyWith(
          sessions: [initialSession],
          activeSessionId: initialSession.id,
        );
        _saveSessions();
        return;
      }

      // Default new session if clean install
      createNewSession();
    } catch (e, stackTrace) {
      AppLogger.error('ChatbotNotifier', 'Error loading sessions', error: e, stackTrace: stackTrace);
      createNewSession();
    }
  }

  Future<void> _saveSessions() async {
    AppLogger.action('ChatbotNotifier', 'Save chat sessions');
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsJson = jsonEncode(state.sessions.map((s) => s.toJson()).toList());
      await prefs.setString(_sessionsKey, sessionsJson);
      AppLogger.database('SAVE', 'SharedPreferences', data: {
        'key': _sessionsKey,
        'sessionsCount': state.sessions.length,
      });
    } catch (e, stackTrace) {
      AppLogger.error('ChatbotNotifier', 'Error saving sessions', error: e, stackTrace: stackTrace);
    }
  }

  String _getCurrentTimestamp() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void createNewSession({String? title}) {
    final newId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    final nowFormatted = DateFormat('d MMM, HH:mm', 'id').format(DateTime.now());

    final initialGreeting = ChatMessage(
      text: 'Halo! Saya Gizilens AI. Ada yang bisa saya bantu seputar gizi dan tumbuh kembang anak hari ini?',
      isUser: false,
      timestamp: _getCurrentTimestamp(),
    );

    final newSession = ChatSessionModel(
      id: newId,
      title: title ?? 'Percakapan Baru',
      createdAt: nowFormatted,
      targetProfile: state.currentProfile,
      messages: [initialGreeting],
    );

    final updatedSessions = [newSession, ...state.sessions];

    state = state.copyWith(
      sessions: updatedSessions,
      activeSessionId: newId,
    );

    _saveSessions();
    AppLogger.info('ChatbotNotifier', 'New session created', data: {'id': newId, 'title': newSession.title});
  }

  void switchSession(String sessionId) {
    AppLogger.action('ChatbotNotifier', 'Switch session', data: {'sessionId': sessionId});
    final targetSession = state.sessions.firstWhereOrNull((s) => s.id == sessionId);
    if (targetSession != null) {
      state = state.copyWith(
        activeSessionId: sessionId,
        currentProfile: targetSession.targetProfile,
      );
    }
  }

  void deleteSession(String sessionId) {
    AppLogger.action('ChatbotNotifier', 'Delete session', data: {'sessionId': sessionId});
    final updatedSessions = state.sessions.where((s) => s.id != sessionId).toList();

    if (updatedSessions.isEmpty) {
      state = state.copyWith(sessions: []);
      createNewSession();
    } else {
      final newActiveId = state.activeSessionId == sessionId ? updatedSessions.first.id : state.activeSessionId;
      state = state.copyWith(
        sessions: updatedSessions,
        activeSessionId: newActiveId,
      );
      _saveSessions();
    }
  }

  void setProfile(String profileName) {
    AppLogger.action('ChatbotNotifier', 'Set profile', data: {'profileName': profileName});
    state = state.copyWith(currentProfile: profileName);

    // Update active session profile
    final active = state.activeSession;
    if (active != null) {
      final updatedActive = active.copyWith(targetProfile: profileName);
      final updatedSessions = state.sessions.map((s) => s.id == active.id ? updatedActive : s).toList();
      state = state.copyWith(sessions: updatedSessions);
      _saveSessions();
    }
  }

  Future<void> clearHistory() async {
    AppLogger.section('CLEAR CHAT HISTORY');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionsKey);
      await prefs.remove(_legacyHistoryKey);

      state = state.copyWith(sessions: [], activeSessionId: '');
      createNewSession();
      AppLogger.success('ChatbotNotifier', 'All sessions cleared');
    } catch (e, stackTrace) {
      AppLogger.error('ChatbotNotifier', 'Error clearing sessions', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> sendMessage(String text) async {
    AppLogger.section('SEND CHATBOT MESSAGE');
    if (text.trim().isEmpty) return;

    final active = state.activeSession;
    if (active == null) return;

    final timeString = _getCurrentTimestamp();
    final userMessage = ChatMessage(text: text, isUser: true, timestamp: timeString);

    // Auto-generate session title from first user message if title is default
    String sessionTitle = active.title;
    if (sessionTitle == 'Percakapan Baru') {
      final cleanText = text.trim();
      sessionTitle = cleanText.length > 28 ? '${cleanText.substring(0, 25)}...' : cleanText;
    }

    final updatedMessages = [...active.messages, userMessage];
    final updatedActiveSession = active.copyWith(
      title: sessionTitle,
      messages: updatedMessages,
    );

    final updatedSessions = state.sessions.map((s) => s.id == active.id ? updatedActiveSession : s).toList();

    state = state.copyWith(
      sessions: updatedSessions,
      isLoading: true,
    );
    _saveSessions();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final requestBody = {
        'message': text,
        'target_profile': state.currentProfile,
      };

      AppLogger.network('ChatbotNotifier', 'POST ${ApiConstants.chatbot}', data: requestBody);

      final response = await http.post(
        Uri.parse(ApiConstants.chatbot),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final botMessage = ChatMessage(
          text: data['reply'],
          isUser: false,
          timestamp: _getCurrentTimestamp(),
        );

        final currentActive = state.activeSession;
        if (currentActive != null) {
          final finalMessages = [...currentActive.messages, botMessage];
          final finalSession = currentActive.copyWith(messages: finalMessages);
          final finalSessions = state.sessions.map((s) => s.id == currentActive.id ? finalSession : s).toList();

          state = state.copyWith(
            sessions: finalSessions,
            isLoading: false,
          );
          _saveSessions();
        }
      } else {
        throw Exception('Gagal mendapatkan balasan dari AI Server.');
      }
    } catch (e, stackTrace) {
      AppLogger.error('ChatbotNotifier', 'Error sending message', error: e, stackTrace: stackTrace);

      final errorMessage = ChatMessage(
        text: 'Maaf, terjadi gangguan koneksi. Pastikan server aktif.',
        isUser: false,
        timestamp: timeString,
      );

      final currentActive = state.activeSession;
      if (currentActive != null) {
        final finalMessages = [...currentActive.messages, errorMessage];
        final finalSession = currentActive.copyWith(messages: finalMessages);
        final finalSessions = state.sessions.map((s) => s.id == currentActive.id ? finalSession : s).toList();

        state = state.copyWith(
          sessions: finalSessions,
          isLoading: false,
        );
      }
    }
  }
}
