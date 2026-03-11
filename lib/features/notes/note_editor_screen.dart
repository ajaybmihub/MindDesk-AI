/// note_editor_screen.dart
/// Full-featured note editor with AI summarization support.
/// Supports create/edit mode, optional image attachment, and AI summary display.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../providers/auth_provider.dart';
import '../../providers/note_provider.dart';
import '../../services/ai_service.dart';
import '../../models/note_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_keys.dart';
import '../../core/utils/app_utils.dart';
import '../widgets/loading_button.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteModel? existingNote;

  const NoteEditorScreen({super.key, this.existingNote});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSaving = false;
  bool get _isEditing => widget.existingNote != null;

  // AI summary state
  String? _aiSummary;

  // Image state
  File? _selectedImage;
  String? _existingImageUrl;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _titleController.text = widget.existingNote!.title;
      _contentController.text = widget.existingNote!.content;
      _aiSummary = widget.existingNote!.summary;
      _existingImageUrl = widget.existingNote!.imageUrl;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // ─── Save Note ────────────────────────────────────────────────────────
  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty) {
      AppUtils.showErrorSnackBar(context, 'Please enter a title');
      return;
    }
    if (_contentController.text.trim().isEmpty) {
      AppUtils.showErrorSnackBar(context, 'Please write some content');
      return;
    }

    setState(() => _isSaving = true);
    final noteProvider = context.read<NoteProvider>();
    final userId = context.read<AuthProvider>().user!.uid;

    try {
      // Upload image to Firebase Storage if a new image was selected
      String? imageUrl = _existingImageUrl;
      if (_selectedImage != null) {
        imageUrl = await _uploadImage(userId);
      }

      if (_isEditing) {
        await noteProvider.updateNote(
          widget.existingNote!.id,
          _titleController.text.trim(),
          _contentController.text.trim(),
          imageUrl: imageUrl,
        );
        if (mounted) AppUtils.showSuccessSnackBar(context, 'Note updated!');
      } else {
        await noteProvider.addNote(
          userId: userId,
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          imageUrl: imageUrl,
        );
        if (mounted) AppUtils.showSuccessSnackBar(context, 'Note saved!');
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, 'Failed to save note');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ─── Upload Image to Firebase Storage ────────────────────────────────
  Future<String?> _uploadImage(String userId) async {
    if (_selectedImage == null) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('note_images')
        .child(userId)
        .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

    await ref.putFile(_selectedImage!);
    return await ref.getDownloadURL();
  }

  // ─── Pick Image ───────────────────────────────────────────────────────
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  // ─── AI Summarize ─────────────────────────────────────────────────────
  Future<void> _summarizeWithAI() async {
    if (_contentController.text.trim().isEmpty) {
      AppUtils.showErrorSnackBar(context, 'Write some content first!');
      return;
    }

    // Uses the centralized Groq API key from api_keys.dart
    final aiService = AiService(apiKey: ApiKeys.groqApiKey);
    final noteProvider = context.read<NoteProvider>();

    // If note is already saved, update it; else summarize in-memory
    if (_isEditing) {
      final summary = await noteProvider.summarizeNote(
        noteId: widget.existingNote!.id,
        content: _contentController.text.trim(),
        aiService: aiService,
      );
      if (summary != null && mounted) {
        setState(() => _aiSummary = summary);
        AppUtils.showSuccessSnackBar(context, 'Summary generated!');
      }
    } else {
      // For new notes, summarize without saving to Firestore yet
      try {
        final summary =
            await aiService.summarizeNote(_contentController.text.trim());
        if (mounted) {
          setState(() => _aiSummary = summary);
          AppUtils.showSuccessSnackBar(context, 'Summary generated!');
        }
      } catch (e) {
        if (mounted) {
          AppUtils.showErrorSnackBar(context, e.toString());
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final noteProvider = context.watch<NoteProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Note' : 'New Note'),
        actions: [
          // Summarize with AI button
          TextButton.icon(
            onPressed: noteProvider.isSummarizing ? null : _summarizeWithAI,
            icon: noteProvider.isSummarizing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Summarize'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title Field ──────────────────────────────────────────
            TextField(
              controller: _titleController,
              style: theme.textTheme.headlineMedium?.copyWith(fontSize: 22),
              decoration: InputDecoration(
                hintText: 'Note Title',
                hintStyle: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 22,
                  color: AppColors.textSecondaryLight,
                ),
                border: InputBorder.none,
                filled: false,
              ),
              textCapitalization: TextCapitalization.sentences,
            ),

            Divider(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),

            // ── Content Field ────────────────────────────────────────
            TextField(
              controller: _contentController,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.7,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: 'Start writing your notes here...',
                hintStyle: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
                border: InputBorder.none,
                filled: false,
              ),
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
            ),

            // ── Attached Image Preview ────────────────────────────────
            if (_selectedImage != null) ...[
              const SizedBox(height: 16),
              _buildImageSection(isDark),
            ] else if (_existingImageUrl != null) ...[
              const SizedBox(height: 16),
              _buildNetworkImageSection(isDark),
            ],

            // ── AI Summary Section ────────────────────────────────────
            if (_aiSummary != null) ...[
              const SizedBox(height: 24),
              _buildAISummarySection(theme, isDark),
            ],

            const SizedBox(height: 32),

            // ── Action Buttons ─────────────────────────────────────────
            Row(
              children: [
                // Attach image button
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Image'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Save button
                Expanded(
                  child: LoadingButton(
                    label: _isEditing ? 'Update Note' : 'Save Note',
                    isLoading: _isSaving,
                    onPressed: _saveNote,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ─── Local Image Preview ──────────────────────────────────────────────
  Widget _buildImageSection(bool isDark) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            _selectedImage!,
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: () => setState(() => _selectedImage = null),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Remote Image from Firebase Storage ──────────────────────────────
  Widget _buildNetworkImageSection(bool isDark) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            _existingImageUrl!,
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: () => setState(() => _existingImageUrl = null),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }

  // ─── AI Summary Display ───────────────────────────────────────────────
  Widget _buildAISummarySection(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.08),
            AppColors.accent.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'AI Summary',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _aiSummary = null),
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _aiSummary ?? '',
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.6,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
