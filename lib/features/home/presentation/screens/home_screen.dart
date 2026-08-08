import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../notebooks/domain/entities/notebook_entity.dart';
import '../../../notebooks/presentation/providers/notebooks_provider.dart';
import '../../../viewer/presentation/screens/notebook_viewer_screen.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/notebook_carousel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentNotebookIndex = 0;

  Future<void> _confirmAndDelete(NotebookEntity notebook) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Notebook?'),
        content: Text(
          '¿Estás segura de que quieres eliminar? "${notebook.title}"?\n\nEsto también eliminará todas las páginas que contiene. Esta acción no se puede deshacer.',
        ),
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
      ref.read(notebooksProvider.notifier).deleteNotebook(notebook.id);
      setState(() {
        _currentNotebookIndex = 0; // Reset index to avoid out of bounds
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notebooksAsync = ref.watch(notebooksProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const HomeTopBar(),
                const SizedBox(height: 16),
                Expanded(
                  child: notebooksAsync.when(
                    data: (notebooks) => NotebookCarousel(
                      notebooks: notebooks,
                      onPageChanged: (idx) {
                        setState(() {
                          _currentNotebookIndex = idx;
                        });
                      },
                      onNotebookTap: (notebook) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => NotebookViewerScreen(
                              notebookId: notebook.id,
                              notebookTitle: notebook.title,
                            ),
                          ),
                        );
                      },
                    ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(child: Text('Error: $err')),
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: HomeBottomBar(
                  onAddPressed: () {
                    ref
                        .read(notebooksProvider.notifier)
                        .createNotebook(
                          NotebookEntity(
                            id: 0,
                            title: 'New Notebook',
                            coverImagePath: null,
                            createdAt: DateTime.now(),
                          ),
                        );
                  },
                  onDeletePressed: () {
                    final currentNotebooks =
                        ref.read(notebooksProvider).valueOrNull ?? [];
                    if (currentNotebooks.isNotEmpty &&
                        _currentNotebookIndex < currentNotebooks.length) {
                      _confirmAndDelete(
                        currentNotebooks[_currentNotebookIndex],
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
