/// dashboard_screen.dart
/// The main dashboard shown after login.
/// Provides an overview of the user's tasks, notes, and flashcard progress,
/// plus quick access to the AI assistant.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/note_provider.dart';
import '../../providers/flashcard_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_utils.dart';

class DashboardScreen extends StatelessWidget {
  /// Callback to switch tabs in the bottom navigation bar
  final void Function(int) onTabChange;

  const DashboardScreen({super.key, required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Watch providers for real-time updates
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final noteProvider = context.watch<NoteProvider>();
    final flashcardProvider = context.watch<FlashcardProvider>();

    final user = authProvider.user;
    final fullName = user?.name ?? 'Student';
    final firstName = fullName.split(' ').first;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          if (user != null) {
            await Future.wait([
              taskProvider.loadTasks(user.uid),
              noteProvider.loadNotes(user.uid),
              flashcardProvider.loadFlashcards(user.uid),
            ]);
          }
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ─── Modern App Bar ─────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 240,
              collapsedHeight: kToolbarHeight + 20,
              pinned: true,
              stretch: true,
              backgroundColor: AppColors.primary,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Gradient Background
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    // Decorative Abstract Shapes
                    Positioned(
                      top: -50,
                      right: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: -30,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.05),
                        ),
                      ),
                    ),
                    // Content
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 32,
                                  backgroundColor: Colors.white.withOpacity(0.2),
                                  child: Text(
                                    AppUtils.getInitials(fullName),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _getGreeting(),
                                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 16),
                                    ),
                                    GestureDetector(
                                      onTap: () => onTabChange(5), // Redirect to Profile
                                      child: Text(
                                        firstName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ─── Bento Grid Statistics ──────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(theme, 'Overview', 'View progress', () => onTabChange(3)),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: _buildBentoCard(
                                    theme,
                                    title: 'Tasks',
                                    value: taskProvider.pendingCount.toString(),
                                    subtitle: 'Pending',
                                    icon: Icons.checklist_rounded,
                                    color: const Color(0xFF6366F1),
                                    onTap: () => onTabChange(1),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildBentoCard(
                                    theme,
                                    title: 'Notes',
                                    value: noteProvider.noteCount.toString(),
                                    subtitle: 'Total',
                                    icon: Icons.description_rounded,
                                    color: const Color(0xFFEC4899),
                                    onTap: () => onTabChange(2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildBentoCard(
                                    theme,
                                    title: 'Flashcards',
                                    value: flashcardProvider.flashcards.length.toString(),
                                    subtitle: 'Active',
                                    icon: Icons.style_rounded,
                                    color: const Color(0xFFF59E0B),
                                    onTap: () => onTabChange(3),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: _buildBentoCard(
                                    theme,
                                    title: 'Learning Mastery',
                                    value: '${(flashcardProvider.progressPercent * 100).toInt()}%',
                                    subtitle: 'Progress',
                                    icon: Icons.track_changes_rounded,
                                    color: const Color(0xFF10B981),
                                    onTap: () => onTabChange(3),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // ─── Recent Items Section ───────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildSectionHeader(theme, 'Recent Tasks', 'See all', () => onTabChange(1)),
                    const SizedBox(height: 16),
                    _buildRecentTasksList(theme, taskProvider, isDark),
                    const SizedBox(height: 32),
                    _buildSectionHeader(theme, 'Recent Notes', 'See all', () => onTabChange(2)),
                    const SizedBox(height: 16),
                    _buildRecentNotesList(theme, noteProvider, isDark),
                  ],
                ),
              ),
            ),

            // ─── AI Assistant Quick Action ──────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 40),
              sliver: SliverToBoxAdapter(
                child: _buildAiAssistantCard(theme, isDark, context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Widget Components ────────────────────────────────────────────────

  Widget _buildSectionHeader(ThemeData theme, String title, String action, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildBentoCard(
    ThemeData theme, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const Spacer(),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 28,
                letterSpacing: -1,
              ),
            ),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: 12, // Reduced font size to prevent wrapping
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTasksList(ThemeData theme, TaskProvider provider, bool isDark) {
    final recentTasks = provider.tasks.take(3).toList();

    if (recentTasks.isEmpty) {
      return _buildEmptyState(theme, 'No active tasks found', Icons.check_circle_outline_rounded);
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: recentTasks.asMap().entries.map((entry) {
          final i = entry.key;
          final task = entry.value;
          return Column(
            children: [
              ListTile(
                onTap: () => onTabChange(1),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppUtils.getPriorityColor(task.priority).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.assignment_rounded,
                      color: AppUtils.getPriorityColor(task.priority),
                      size: 20,
                    ),
                  ),
                ),
                title: Text(
                  task.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    decoration: task.status == 'Completed' ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(task.status, style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              ),
              if (i < recentTasks.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(height: 1, color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1)),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRecentNotesList(ThemeData theme, NoteProvider provider, bool isDark) {
    final recentNotes = provider.notes.take(2).toList();

    if (recentNotes.isEmpty) {
      return _buildEmptyState(theme, 'No notes found', Icons.description_outlined);
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: recentNotes.asMap().entries.map((entry) {
          final i = entry.key;
          final note = entry.value;
          return Column(
            children: [
              ListTile(
                onTap: () => onTabChange(2),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.pink.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.description_outlined, color: Colors.pink, size: 20),
                  ),
                ),
                title: Text(
                  note.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                subtitle: Text(
                  AppUtils.formatDate(note.createdAt),
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              ),
              if (i < recentNotes.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(height: 1, color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1)),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAiAssistantCard(ThemeData theme, bool isDark, BuildContext context) {
    return GestureDetector(
      onTap: () => onTabChange(4),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.blueAccent, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI Study Assistant',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get instant answers to your complex topics',
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(40),
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey.withOpacity(0.8), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }
}
