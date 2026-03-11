/// main_screen.dart
/// The main shell screen containing the Bottom Navigation Bar.
/// This is shown after successful authentication.
/// It manages which of the 5 tabs is currently visible.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../providers/note_provider.dart';
import '../providers/flashcard_provider.dart';
import '../core/theme/app_colors.dart';
import 'dashboard/dashboard_screen.dart';
import 'tasks/task_list_screen.dart';
import 'notes/notes_screen.dart';
import 'flashcards/flashcard_screen.dart';
import 'ai_assistant/ai_chat_screen.dart';
import 'profile/profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  String? _lastShownError;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAllData();
      _setupErrorListeners();
      _setupAuthListener();
    });
  }

  void _setupAuthListener() {
    final auth = context.read<AuthProvider>();
    auth.addListener(() {
      if (auth.isAuthenticated && auth.user != null) {
        if (_currentUserId != auth.user!.uid) {
           _loadAllData();
        }
      }
    });
  }

  void _loadAllData() {
    final auth = context.read<AuthProvider>();
    final userId = auth.user?.uid;

    if (userId == null) return;
    if (_currentUserId == userId) return;

    _currentUserId = userId;
    debugPrint('MainScreen: Loading all data for user $userId');
    
    context.read<TaskProvider>().loadTasks(userId);
    context.read<NoteProvider>().loadNotes(userId);
    context.read<FlashcardProvider>().loadFlashcards(userId);
  }

  void _setupErrorListeners() {
    Future.microtask(() {
      final taskProvider = context.read<TaskProvider>();
      final noteProvider = context.read<NoteProvider>();
      final flashcardProvider = context.read<FlashcardProvider>();

      taskProvider.addListener(() => _handleProviderError(taskProvider.error, taskProvider.clearError));
      noteProvider.addListener(() => _handleProviderError(noteProvider.error, noteProvider.clearError));
      flashcardProvider.addListener(() => _handleProviderError(flashcardProvider.error, flashcardProvider.clearError));
    });
  }

  void _handleProviderError(String? error, VoidCallback clear) {
    if (error == null || !mounted) return;
    if (error == _lastShownError) return; // Prevent duplicate snackbars

    _lastShownError = error;
    
    String message = error;
    if (error.contains('failed-precondition') || error.contains('index')) {
      message = 'Database index building. Live updates might be delayed for a few minutes.';
    } else if (error.contains('permission-denied')) {
      message = 'Access denied. Please check your App Check settings.';
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'OK', 
          textColor: Colors.white, 
          onPressed: () {
            _lastShownError = null;
            clear();
          }
        ),
      ),
    ).closed.then((_) {
      _lastShownError = null;
    });
    
    clear();
  }

  /// Public method so child widgets (like DashboardScreen) can trigger tab changes
  void _changeTab(int index) {
    setState(() => _currentIndex = index);
  }

  // ─── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // The 5 main screens/tabs of the app
    // DashboardScreen receives the tab change callback so it can
    // navigate to other tabs when the user taps a stat card.
    final List<Widget> screens = [
      DashboardScreen(onTabChange: _changeTab),
      const TaskListScreen(),
      const NotesScreen(),
      const FlashcardScreen(),
      const AiChatScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        // IndexedStack keeps all screens alive (maintains scroll position, state)
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _changeTab,
          type: BottomNavigationBarType.fixed, // Better for 6 items
          selectedFontSize: 10,
          unselectedFontSize: 10,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.task_outlined),
              activeIcon: Icon(Icons.task_rounded),
              label: 'Tasks',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.sticky_note_2_outlined),
              activeIcon: Icon(Icons.sticky_note_2_rounded),
              label: 'Notes',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.style_outlined),
              activeIcon: Icon(Icons.style_rounded),
              label: 'Projects',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.smart_toy_outlined),
              activeIcon: Icon(Icons.smart_toy_rounded),
              label: 'AI Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
