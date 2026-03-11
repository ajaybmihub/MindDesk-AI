/// ai_service.dart
/// Handles all OpenAI API communication for MindDesk AI.
/// Uses the OpenAI Chat Completions API (gpt-3.5-turbo).
///
/// Features:
///   - AI assistant chat
///   - Note summarization
///   - Flashcard generation from text

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';

class AiService {
  // ─── API Configuration ────────────────────────────────────────────────
  /// Your OpenAI API key.
  /// IMPORTANT for production: Do NOT hardcode API keys in the app.
  /// Use Firebase Remote Config or a backend proxy to store securely.
  /// For this project (university demo), we store it as a constant.
  final String _apiKey;

  AiService({required String apiKey}) : _apiKey = apiKey;

  // ─── Core API Call ────────────────────────────────────────────────────
  /// Sends messages to the OpenAI Chat Completions API.
  /// Automatically retries once after 6 seconds on rate limit (429) errors.
  Future<String> _callOpenAI(
    List<Map<String, String>> messages, {
    int retryCount = 0,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(AppConstants.openAiApiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_apiKey',
            },
            body: jsonEncode({
              'model': AppConstants.openAiModel,
              'messages': messages,
              'max_tokens': 800,
              'temperature': 0.7,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'] as String;
        return content.trim();
      } else if (response.statusCode == 401) {
        throw Exception(
          'Invalid API key. Check your key at platform.openai.com/api-keys',
        );
      } else if (response.statusCode == 429) {
        // Rate limited — auto-retry once after a short delay
        if (retryCount < 1) {
          await Future.delayed(const Duration(seconds: 6));
          return await _callOpenAI(messages, retryCount: retryCount + 1);
        }
        throw Exception(
          'OpenAI rate limit reached. Your free quota may be exhausted.\n'
          'Add billing at platform.openai.com/billing to continue.',
        );
      } else if (response.statusCode == 503) {
        throw Exception('OpenAI servers are busy. Please try again shortly.');
      } else {
        try {
          final errorData = jsonDecode(response.body);
          throw Exception(errorData['error']['message'] ?? 'API call failed');
        } catch (_) {
          throw Exception('API call failed (${response.statusCode})');
        }
      }
    } on http.ClientException {
      throw Exception('Network error. Please check your internet connection.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Unexpected error: $e');
    }
  }


  // ─── AI Assistant Chat ────────────────────────────────────────────────
  /// Sends a user's academic question to the AI and gets a response.
  ///
  /// [conversationHistory] contains the prior messages in the conversation,
  /// allowing the AI to maintain context across multiple turns.
  Future<String> chatWithAI({
    required String userMessage,
    List<Map<String, String>>? conversationHistory,
  }) async {
    // Build the full message list starting with the system prompt
    final List<Map<String, String>> messages = [
      {
        'role': 'system',
        'content': AppConstants.aiSystemPrompt,
      },
      // Include conversation history if provided (for context)
      if (conversationHistory != null) ...conversationHistory,
      {
        'role': 'user',
        'content': userMessage,
      },
    ];

    return await _callOpenAI(messages);
  }

  // ─── Note Summarization ───────────────────────────────────────────────
  /// Summarizes the given note content into bullet points.
  /// Returns the AI-generated summary as a formatted string.
  Future<String> summarizeNote(String noteContent) async {
    if (noteContent.trim().isEmpty) {
      throw Exception('Cannot summarize an empty note.');
    }

    final messages = [
      {
        'role': 'system',
        'content': 'You are a helpful study assistant. Summarize academic content clearly and concisely.',
      },
      {
        'role': 'user',
        'content': AppConstants.summarizePrompt + noteContent,
      },
    ];

    return await _callOpenAI(messages);
  }

  // ─── Flashcard Generation ─────────────────────────────────────────────
  /// Generates a list of question-answer flashcard pairs from the given text.
  ///
  /// Returns a list of maps: [{"question": "...", "answer": "..."}]
  /// The AI is instructed to return JSON, which is parsed here.
  Future<List<Map<String, String>>> generateFlashcards(String noteContent) async {
    if (noteContent.trim().isEmpty) {
      throw Exception('Cannot generate flashcards from empty content.');
    }

    final messages = [
      {
        'role': 'system',
        'content':
            'You are a study assistant. Generate flashcard question-answer pairs. '
            'Always respond with ONLY a valid JSON array, no extra text.',
      },
      {
        'role': 'user',
        'content': AppConstants.flashcardPrompt + noteContent,
      },
    ];

    final response = await _callOpenAI(messages);

    try {
      // Extract JSON from the response (sometimes the AI wraps it in markdown)
      String jsonString = response;
      if (response.contains('```')) {
        final regex = RegExp(r'\[.*?\]', dotAll: true);
        final match = regex.firstMatch(response);
        jsonString = match?.group(0) ?? '[]';
      }

      final List<dynamic> parsed = jsonDecode(jsonString);

      // Convert to the expected format
      return parsed.map<Map<String, String>>((item) {
        return {
          'question': item['question']?.toString() ?? '',
          'answer': item['answer']?.toString() ?? '',
        };
      }).where((card) =>
          card['question']!.isNotEmpty && card['answer']!.isNotEmpty)
          .toList();
    } catch (e) {
      throw Exception('Failed to parse flashcard response. Please try again.');
    }
  }
}
