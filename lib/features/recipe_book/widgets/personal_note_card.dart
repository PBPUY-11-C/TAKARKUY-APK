import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';
import '../providers/recipe_detail_provider.dart';

/// Kartu Catatan Pribadi resep: mendukung tambah/ubah melalui lembar editor aman-keyboard,
/// serta hapus dengan gesture geser (`Dismissible`) maupun tombol yang bisa di-Undo.
class PersonalNoteCard extends StatelessWidget {
  const PersonalNoteCard({
    super.key,
    required this.recipeCode,
    required this.note,
    required this.saving,
    required this.onSave,
    required this.onDeleteWithUndo,
  });

  final String recipeCode;
  final RecipeNote? note;
  final bool saving;
  final Future<bool> Function(String content) onSave;
  final VoidCallback onDeleteWithUndo;

  Future<void> _openEditor(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _NoteEditorSheet(
        initialContent: note?.content ?? '',
        onSave: onSave,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentNote = note;
    if (currentNote == null || currentNote.content.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.sticky_note_2_outlined,
                color: AppColors.green,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan Pribadi',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Simpan tips takaran atau penyesuaian bumbu versimu.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: saving ? null : () => _openEditor(context),
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: const Text('Tulis'),
            ),
          ],
        ),
      );
    }

    return Dismissible(
      key: ValueKey<String>(
        'recipe-note-$recipeCode-${currentNote.content.hashCode}',
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDeleteWithUndo(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus catatan',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.sticky_note_2_rounded,
                  size: 19,
                  color: AppColors.green,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Catatan Pribadi Saya',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.green,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah catatan',
                  visualDensity: VisualDensity.compact,
                  onPressed: saving ? null : () => _openEditor(context),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: AppColors.green,
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus catatan',
                  visualDensity: VisualDensity.compact,
                  onPressed: saving ? null : onDeleteWithUndo,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              currentNote.content,
              style: const TextStyle(
                color: AppColors.ink,
                height: 1.45,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tips: geser kartu ini ke kiri untuk menghapus cepat.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteEditorSheet extends StatefulWidget {
  const _NoteEditorSheet({
    required this.initialContent,
    required this.onSave,
  });

  final String initialContent;
  final Future<bool> Function(String content) onSave;

  @override
  State<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<_NoteEditorSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialContent,
  );
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = 'Isi catatan terlebih dahulu sebelum menyimpan.');
      return;
    }
    if (trimmed.length > RecipeDetailProvider.maxNoteLength) {
      setState(
        () => _errorText =
            'Catatan maksimal ${RecipeDetailProvider.maxNoteLength} karakter.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final ok = await widget.onSave(trimmed);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          final length = value.text.trim().length;
          final overLimit = length > RecipeDetailProvider.maxNoteLength;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.initialContent.isEmpty
                    ? 'Tulis Catatan Pribadi'
                    : 'Ubah Catatan Pribadi',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Contoh: Kurangi cabai jika masak untuk makan malam...',
                  errorText: _errorText,
                  counterText:
                      '$length/${RecipeDetailProvider.maxNoteLength} karakter',
                  counterStyle: TextStyle(
                    color: overLimit ? AppColors.danger : AppColors.muted,
                  ),
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: (_submitting || overLimit) ? null : _submit,
                      child: Text(_submitting ? 'Menyimpan...' : 'Simpan Catatan'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
