/// flashcard_screen.dart — Final Optimized Version
/// Fixes:
///   1. Lag: Removed awaits from UI buttons (Optimistic UI).
///   2. Bugs: Fixed progress header sync on completion.
///   3. UI: Premium completion screen with stats.
///   4. Feature: Reset progress option.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/flashcard_provider.dart';
import '../../providers/note_provider.dart';
import '../../services/ai_service.dart';
import '../../models/flashcard_model.dart';
import '../../models/note_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_utils.dart';
import '../../core/constants/api_keys.dart';

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  int _currentIndex = 0;
  bool _showingAnswer = false;

  void _flipCard() {
    setState(() => _showingAnswer = !_showingAnswer);
  }

  void _nextCard(int total) {
    setState(() {
      _showingAnswer = false;
      if (_currentIndex < total) {
        _currentIndex++;
      }
    });
  }

  Future<void> _resetAll(String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Progress?'),
        content: const Text('This will mark all your mastered cards back to "Review Required".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reset Everything'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<FlashcardProvider>().resetProgress(userId);
      setState(() {
        _currentIndex = 0;
        _showingAnswer = false;
      });
      if (mounted) AppUtils.showSuccessSnackBar(context, 'Progress reset! 🔄');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flashProvider = context.watch<FlashcardProvider>();
    final cards = flashProvider.flashcards;
    final user = context.read<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcards'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset Progress',
            onPressed: user != null ? () => _resetAll(user.uid) : null,
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome_rounded),
            tooltip: 'Generate from Notes',
            onPressed: () => _showGenerateDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Flashcard',
            onPressed: () => _showAddFlashcardDialog(context),
          ),
        ],
      ),
      body: flashProvider.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : cards.isEmpty
              ? _buildEmptyState(theme, context)
              : Column(
                  children: [
                    _ProgressHeader(currentIndex: _currentIndex),
                    Expanded(
                      child: _currentIndex < cards.length
                          ? _FlipCardArea(
                              card: cards[_currentIndex],
                              showingAnswer: _showingAnswer,
                              onTap: _flipCard,
                              onLongPress: (card) => _showDeleteDialog(context, card),
                            )
                          : _buildCompletionScreen(theme),
                    ),
                    if (_currentIndex < cards.length)
                      _ActionButtons(
                        card: cards[_currentIndex],
                        total: cards.length,
                        onNext: () => _nextCard(cards.length),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
    );
  }

  Widget _buildCompletionScreen(ThemeData theme) {
    final provider = context.read<FlashcardProvider>();
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 80)),
            const SizedBox(height: 24),
            const Text(
              'Session Complete!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              'You\'ve reached the end of your card deck. Keep practicing to achieve 100% mastery.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatColumn(label: 'Total', value: provider.flashcards.length.toString(), color: AppColors.primary),
                _StatColumn(label: 'Mastered', value: provider.knownCount.toString(), color: AppColors.success),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => setState(() {
                  _currentIndex = 0;
                  _showingAnswer = false;
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Restart Session', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style_rounded, size: 72, color: AppColors.primary.withOpacity(0.3)),
            const SizedBox(height: 16),
            const Text('No Flashcards Yet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Create cards manually or generate them from your notes using AI.', textAlign: TextAlign.center),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showAddFlashcardDialog(context),
                    child: const Text('Manual'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showGenerateDialog(context),
                    child: const Text('Generate AI'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Dialogs ──────────────────────────────────────────────────────────
  void _showDeleteDialog(BuildContext context, FlashcardModel card) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Card?'),
        content: Text('"${AppUtils.truncate(card.question, 50)}"'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FlashcardProvider>().deleteFlashcard(card.id);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddFlashcardDialog(BuildContext context) {
    final qController = TextEditingController();
    final aController = TextEditingController();
    final userId = context.read<AuthProvider>().user!.uid;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: qController, decoration: const InputDecoration(labelText: 'Question'), maxLines: 2),
            const SizedBox(height: 12),
            TextField(controller: aController, decoration: const InputDecoration(labelText: 'Answer'), maxLines: 2),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (qController.text.isEmpty || aController.text.isEmpty) return;
              await context.read<FlashcardProvider>().addFlashcard(
                    userId: userId,
                    question: qController.text.trim(),
                    answer: aController.text.trim(),
                  );
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('Add Card'),
          ),
        ],
      ),
    );
  }

  void _showGenerateDialog(BuildContext context) {
    final noteProvider = context.read<NoteProvider>();
    final userId = context.read<AuthProvider>().user!.uid;
    NoteModel? selectedNote;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isGen = context.watch<FlashcardProvider>().isGenerating;
          return AlertDialog(
            title: const Text('Generate with AI'),
            content: noteProvider.notes.isEmpty
                ? const Text('Please create a note first.')
                : DropdownButtonFormField<NoteModel>(
                    hint: const Text('Select a note'),
                    value: selectedNote,
                    items: noteProvider.notes.map((n) => DropdownMenuItem(value: n, child: Text(AppUtils.truncate(n.title, 30)))).toList(),
                    onChanged: isGen ? null : (n) => setDialogState(() => selectedNote = n),
                  ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: selectedNote == null || isGen ? null : () async {
                  setDialogState(() {});
                  final count = await context.read<FlashcardProvider>().generateFlashcardsFromNote(
                    userId: userId,
                    noteContent: selectedNote!.content,
                    aiService: AiService(apiKey: ApiKeys.groqApiKey),
                    sourceNoteId: selectedNote!.id,
                  );
                  if (mounted) Navigator.pop(ctx);
                  if (count > 0) AppUtils.showSuccessSnackBar(context, '$count cards generated 🤖');
                },
                child: Text(isGen ? 'Thinking...' : 'Generate'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Sub-Widgets ───────────────────────────────────────────────────────

class _ProgressHeader extends StatelessWidget {
  final int currentIndex;
  const _ProgressHeader({required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = context.select<FlashcardProvider, int>((p) => p.flashcards.length);
    final mastery = context.select<FlashcardProvider, double>((p) => p.progressPercent);
    
    // Correctly show session progress (1/3, 2/3, etc)
    final sessionDisplay = currentIndex >= total ? total : currentIndex + 1;
    final sessionProgress = total == 0 ? 0.0 : (currentIndex / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      color: theme.brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Card $sessionDisplay of $total', style: const TextStyle(fontWeight: FontWeight.w700)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text('Mastery: ${(mastery * 100).toInt()}%', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: sessionProgress,
              minHeight: 6,
              backgroundColor: Colors.grey.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlipCardArea extends StatelessWidget {
  final FlashcardModel card;
  final bool showingAnswer;
  final VoidCallback onTap;
  final Function(FlashcardModel) onLongPress;

  const _FlipCardArea({required this.card, required this.showingAnswer, required this.onTap, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GestureDetector(
          onTap: onTap,
          onLongPress: () => onLongPress(card),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: showingAnswer ? math.pi : 0),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            builder: (context, value, child) {
              final isBack = value > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(value),
                child: isBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _CardFace(label: 'ANSWER', content: card.answer, color: AppColors.primary, isAnswer: true),
                      )
                    : _CardFace(label: 'QUESTION', content: card.question, color: AppColors.accent, isAnswer: false),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final String label;
  final String content;
  final Color color;
  final bool isAnswer;
  const _CardFace({required this.label, required this.content, required this.color, required this.isAnswer});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: color.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
            child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 1.5)),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  content,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Text(
            isAnswer ? 'Tap to see question' : 'Tap to see answer',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final FlashcardModel card;
  final int total;
  final VoidCallback onNext;
  const _ActionButtons({required this.card, required this.total, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                context.read<FlashcardProvider>().markForReview(card.id); // No await = no lag
                onNext();
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.orange, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Review Later', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                context.read<FlashcardProvider>().markAsKnown(card.id); // Optimistic UI
                onNext();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Known', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatColumn({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
      ],
    );
  }
}
