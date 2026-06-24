import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../home/presentation/widgets/circular_action_button.dart';
import '../../../sketches/presentation/providers/sketches_provider.dart';
import '../widgets/edit_sketches_modal.dart';
import '../widgets/two_page_spread.dart';

class NotebookViewerScreen extends ConsumerStatefulWidget {
  const NotebookViewerScreen({
    super.key,
    required this.notebookId,
    required this.notebookTitle,
  });

  final int notebookId;
  final String notebookTitle;

  @override
  ConsumerState<NotebookViewerScreen> createState() => _NotebookViewerScreenState();
}

class _NotebookViewerScreenState extends ConsumerState<NotebookViewerScreen> {
  bool _showMenus = true;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleMenus() {
    setState(() {
      _showMenus = !_showMenus;
    });
  }

  void _openEditModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.8,
        child: EditSketchesModal(notebookId: widget.notebookId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sketchesAsync = ref.watch(sketchesProvider(widget.notebookId));

    return Scaffold(
      backgroundColor: const Color(0xFFF0EAD6), // Color papel base
      body: GestureDetector(
        onTap: _toggleMenus,
        // Pinch to zoom out gesture implementation (esbozo)
        onScaleUpdate: (details) {
          if (details.scale < 0.8) {
            Navigator.of(context).pop();
          }
        },
        child: Stack(
          children: [
            // Contenido Principal: El visor de hojas
            Positioned.fill(
              child: SafeArea(
                child: sketchesAsync.when(
                  data: (sketches) => TwoPageSpread(
                    sketches: sketches,
                    pageController: _pageController,
                    onPageChanged: (idx) {
                      // Usar si necesitamos saber la página
                    },
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),
              ),
            ),

            // Menús superpuestos (Animados para desvanecer)
            AnimatedOpacity(
              opacity: _showMenus ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showMenus,
                child: SafeArea(
                  child: Column(
                    children: [
                      // Top Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CircularActionButton(
                              icon: Icons.arrow_back_rounded,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Text(
                              widget.notebookTitle,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Row(
                              children: [
                                CircularActionButton(
                                  icon: Icons.grid_view_rounded,
                                  onPressed: _openEditModal,
                                ),
                                const SizedBox(width: 12),
                                CircularActionButton(
                                  icon: Icons.search_rounded,
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Bottom Bar
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: CircularActionButton(
                          icon: Icons.ios_share_rounded,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
