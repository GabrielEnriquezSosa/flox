import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../notebooks/domain/entities/notebook_entity.dart';
import '../../../notebooks/presentation/providers/notebooks_provider.dart';
import '../../../viewer/presentation/screens/notebook_viewer_screen.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/notebook_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                      onNotebookTap: (notebook) {
                        // Navegar al visor (Fase 4)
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
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(child: Text('Error: $err')),
                  ),
                ),
                // Espacio para la barra inferior flotante
                const SizedBox(height: 100),
              ],
            ),
            
            // Barra inferior flotante
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: HomeBottomBar(
                  onAddPressed: () {
                    // Crear un cuaderno de prueba
                    ref.read(notebooksProvider.notifier).createNotebook(
                      NotebookEntity(
                        id: 0, // Ignorado al insertar
                        title: 'New Notebook',
                        coverImagePath: null,
                        createdAt: DateTime.now(),
                      ),
                    );
                  },
                  onDeletePressed: () {
                    // Borrar (lógica a implementar seleccionando el actual)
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
