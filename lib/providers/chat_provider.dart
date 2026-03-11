/// chat_provider.dart
/// State management for the AI Assistant chat module using Provider.
/// Manages both live UI messages and persistent Firestore history.

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../services/ai_service.dart';
import '../models/chat_model.dart';

/// Represents a single message in the chat UI with a sender type
class ChatMessage {
  final String text;
  final bool isUser; // true = user bubble, false = AI bubble
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  // ─── State ────────────────────────────────────────────────────────────
  /// In-memory list of messages for the current session's UI
  List<ChatMessage> _messages = [];

  bool _isLoading = false;   // True while waiting for AI response
  bool _isTyping = false;    // Typing indicator state
  String? _error;
  StreamSubscription? _subscription;

  // ─── Getters ──────────────────────────────────────────────────────────
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;
  String? get error => _error;

  // ─── Load Chat History from Firestore ─────────────────────────────────
  /// Called when the chat screen opens. Loads prior conversation from Firestore.
  void loadChatHistory(String userId) {
    _subscription?.cancel();
    _subscription = _firestoreService.getChatHistory(userId).listen((chats) {
      // Rebuild the UI message list from Firestore data
      _messages = [];
      for (final chat in chats) {
        _messages.add(ChatMessage(
          text: chat.message,
          isUser: true,
          timestamp: chat.timestamp,
        ));
        _messages.add(ChatMessage(
          text: chat.response,
          isUser: false,
          timestamp: chat.timestamp,
        ));
      }
      notifyListeners();
    });
  }

  /// Cancels subscriptions and clears messages. Called on logout.
  void clearData() {
    _subscription?.cancel();
    _subscription = null;
    _messages = [];
    _error = null;
    notifyListeners();
  }

  // ─── Send Message ─────────────────────────────────────────────────────
  /// Sends the user's message to the AI, displays both messages in UI,
  /// and persists the exchange to Firestore.
  Future<void> sendMessage({
    required String userId,
    required String message,
    required AiService aiService,
  }) async {
    if (message.trim().isEmpty) return;

    // Add user's message to UI immediately (optimistic update)
    final userMessage = ChatMessage(
      text: message.trim(),
      isUser: true,
      timestamp: DateTime.now(),
    );
    _messages.add(userMessage);
    _isTyping = true;
    notifyListeners();

    try {
      // Build conversation history for context (max last 10 messages)
      final history = _getConversationHistory();

      // Send to OpenAI
      final response = await aiService.chatWithAI(
        userMessage: message.trim(),
        conversationHistory: history,
      );

      // Add AI response to UI
      final aiMessage = ChatMessage(
        text: response,
        isUser: false,
        timestamp: DateTime.now(),
      );
      _messages.add(aiMessage);

      // Persist to Firestore
      final chatModel = ChatModel(
        id: '',
        userId: userId,
        message: message.trim(),
        response: response,
        timestamp: DateTime.now(),
      );
      await _firestoreService.saveChatMessage(chatModel);
    } catch (e) {
      _error = e.toString();
      // Add error message to chat UI
      _messages.add(ChatMessage(
        text: '⚠️ ${e.toString()}',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    } finally {
      _isTyping = false;
      notifyListeners();
    }
  }

  // ─── Clear Chat ───────────────────────────────────────────────────────
  Future<void> clearChat(String userId) async {
    _messages.clear();
    notifyListeners();
    await _firestoreService.clearChatHistory(userId);
  }

  // ─── Conversation History Builder ─────────────────────────────────────
  /// Extracts the last 10 messages as OpenAI-formatted context.
  List<Map<String, String>> _getConversationHistory() {
    // Take last 10 messages for context (to avoid token overflow)
    final recentMessages = _messages.length > 10
        ? _messages.sublist(_messages.length - 10)
        : _messages;

    return recentMessages.map((msg) => {
      'role': msg.isUser ? 'user' : 'assistant',
      'content': msg.text,
    }).toList();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
