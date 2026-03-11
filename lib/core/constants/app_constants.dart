/// app_constants.dart
/// Global constants used throughout the MindDesk AI app.
/// Centralizes magic strings, route names, etc.

class AppConstants {
  AppConstants._();

  // ─── App Info ────────────────────────────────────────────────────────────
  static const String appName = 'MindDesk AI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Your AI-powered study companion';

  // ─── Route Names ─────────────────────────────────────────────────────────
  static const String routeSplash = '/';
  static const String routeLogin = '/login';
  static const String routeSignup = '/signup';
  static const String routeForgotPassword = '/forgot-password';
  static const String routeMain = '/main';
  static const String routeAddTask = '/add-task';
  static const String routeNoteEditor = '/note-editor';
  static const String routeFlashcard = '/flashcard';

  // ─── Firestore Collection Names ──────────────────────────────────────────
  static const String colUsers = 'users';
  static const String colTasks = 'tasks';
  static const String colNotes = 'notes';
  static const String colFlashcards = 'flashcards';
  static const String colChats = 'chats';

  // ─── Task Priority ───────────────────────────────────────────────────────
  static const String priorityLow = 'Low';
  static const String priorityMedium = 'Medium';
  static const String priorityHigh = 'High';

  // ─── Task Status ─────────────────────────────────────────────────────────
  static const String statusTodo = 'To Do';
  static const String statusInProgress = 'In Progress';
  static const String statusCompleted = 'Completed';

  // ─── AI API Settings ─────────────────────────────────────────────────────
  /// Using Groq's free OpenAI-compatible API.
  /// Sign up free at: https://console.groq.com → API Keys
  /// Replace the API key in ai_chat_screen.dart, note_editor_screen.dart,
  /// and flashcard_screen.dart with your Groq key.
  //
  // To switch back to OpenAI (paid), use:
  //   openAiApiUrl = 'https://api.openai.com/v1/chat/completions'
  //   openAiModel  = 'gpt-3.5-turbo'
  static const String openAiApiUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String openAiModel = 'llama-3.1-8b-instant'; // Free & fast on Groq

  // ─── AI Prompts ───────────────────────────────────────────────────────────
  /// System prompt for the AI academic assistant
  static const String aiSystemPrompt =
      'You are MindDesk AI, a helpful and knowledgeable academic assistant. '
      'Help students understand complex topics, summarize content, generate '
      'study flashcards, and provide clear, concise explanations. '
      'Be encouraging, accurate, and educational.';

  /// Prompt template for note summarization
  static const String summarizePrompt =
      'Please summarize the following notes in 3-5 bullet points. '
      'Be concise and highlight the key concepts:\n\n';

  /// Prompt template for flashcard generation
  static const String flashcardPrompt =
      'Generate 5-8 question-answer flashcard pairs from the following text. '
      'Format your response EXACTLY as a JSON array like this:\n'
      '[{"question": "Q1", "answer": "A1"}, {"question": "Q2", "answer": "A2"}]\n\n'
      'Text:\n';

  // ─── UI Constants ────────────────────────────────────────────────────────
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXL = 24.0;
}
