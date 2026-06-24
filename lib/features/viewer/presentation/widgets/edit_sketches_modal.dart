import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../sketches/domain/entities/sketch_entity.dart';
import '../../../sketches/presentation/providers/sketches_provider.dart';

class EditSketchesModal extends ConsumerStatefulWidget {
  const EditSketchesModal({
    super.key,
    required this.notebookId,
  });

  final int notebookId;

  @override
  ConsumerState<EditSketchesModal> createState() => _EditSketchesModalState();
}

class _EditSketchesModalState extends ConsumerState<EditSketchesModal> {
  @override
  Widget build(BuildContext context) {
    final sketchesAsync = ref.watch(sketchesProvider(widget.notebookId));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Edit Pages',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: sketchesAsync.when(
              data: (sketches) {
                if (sketches.isEmpty) {
                  return const Center(child: Text('No pages to edit.'));
                }

                // Usamos ReorderableListView para drag and drop nativo
                return ReorderableListView.builder(
                  itemCount: sketches.length,
                  onReorder: (oldIndex, newIndex) {
                    if (oldIndex < newIndex) {
                      newIndex -= 1;
                    }
                    final updatedList = List<SketchEntity>.from(sketches);
                    final item = updatedList.removeAt(oldIndex);
                    updatedList.insert(newIndex, item);

                    final orderedIds = updatedList.map((s) => s.id).toList();
                    ref.read(sketchesProvider(widget.notebookId).notifier).reorderSketches(orderedIds);
                  },
                  itemBuilder: (context, index) {
                    final sketch = sketches[index];
                    return ListTile(
                      key: ValueKey(sketch.id),
                      leading: SizedBox(
                        width: 40,
                        height: 40,
                        child: Image.file(File(sketch.imagePath), fit: BoxFit.cover),
                      ),
                      title: Text('Page ${index + 1}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                        onPressed: () => _confirmDelete(context, sketch),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          )
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SketchEntity sketch) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Page?'),
        content: const Text('Are you sure you want to permanently delete this page?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      ref.read(sketchesProvider(widget.notebookId).notifier).deleteSketch(sketch.id);
    }
  }
}
