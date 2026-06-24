import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../home/presentation/widgets/circular_action_button.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';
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
  final ImagePicker _picker = ImagePicker();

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

  Future<void> _pickAndAddImage(ImageSource source) async {
    final xFile = await _picker.pickImage(source: source);
    if (xFile == null) return;

    final sketchesAsync = ref.read(sketchesProvider(widget.notebookId));
    final currentCount = sketchesAsync.valueOrNull?.length ?? 0;

    final newSketch = SketchEntity(
      id: 0,
      notebookId: widget.notebookId,
      imagePath: '', 
      orderIndex: currentCount,
      createdAt: DateTime.now(),
    );

    await ref.read(sketchesProvider(widget.notebookId).notifier).addSketch(newSketch, xFile.path);
  }

  @override
  Widget build(BuildContext context) {
    final sketchesAsync = ref.watch(sketchesProvider(widget.notebookId));
    final pagesCount = sketchesAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      // Un color que simula textura de lienzo muy suave
      backgroundColor: const Color(0xFFF7F5F0), 
      body: GestureDetector(
        onTap: _toggleMenus,
        onScaleUpdate: (details) {
          if (details.scale < 0.8) {
            Navigator.of(context).pop();
          }
        },
        child: Stack(
          children: [
            // Contenido Principal: El visor de hojas estilo spread
            Positioned.fill(
              child: SafeArea(
                child: sketchesAsync.when(
                  data: (sketches) => TwoPageSpread(
                    sketches: sketches,
                    pageController: _pageController,
                    onPageChanged: (idx) {},
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),
              ),
            ),

            // Menús superpuestos
            AnimatedOpacity(
              opacity: _showMenus ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showMenus,
                child: SafeArea(
                  child: Column(
                    children: [
                      // Top Bar (Exactamente como el diseño)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Left Buttons
                            Row(
                              children: [
                                CircularActionButton(
                                  icon: Icons.arrow_back_rounded,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 12),
                                CircularActionButton(
                                  icon: Icons.grid_view_rounded,
                                  onPressed: _openEditModal,
                                ),
                              ],
                            ),
                            
                            // Center Title & Subtitle
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.notebookTitle,
                                    style: const TextStyle(
                                      color: Color(0xFF6B7264), // Tono gris/verdoso
                                      fontSize: 22,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.pages_outlined, size: 14, color: Color(0xFF6B7264)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$pagesCount Pages',
                                        style: const TextStyle(
                                          color: Color(0xFF6B7264),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Right Buttons
                            Row(
                              children: [
                                CircularActionButton(
                                  icon: Icons.search_rounded,
                                  onPressed: () {},
                                ),
                                const SizedBox(width: 12),
                                CircularActionButton(
                                  icon: Icons.menu_rounded,
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const Spacer(),
                      
                      // Bottom Action Buttons
                      Padding(
                        padding: const EdgeInsets.only(bottom: 32.0),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF869981).withValues(alpha: 0.9), // Verde oliva sólido para la caja flotante
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularActionButton(
                                icon: Icons.ios_share_rounded,
                                iconColor: Colors.white,
                                backgroundColor: Colors.transparent,
                                onPressed: () {},
                              ),
                              const SizedBox(width: 8),
                              CircularActionButton(
                                icon: Icons.photo_library_rounded,
                                iconColor: Colors.white,
                                backgroundColor: Colors.transparent,
                                onPressed: () => _pickAndAddImage(ImageSource.gallery),
                              ),
                              const SizedBox(width: 8),
                              CircularActionButton(
                                icon: Icons.camera_alt_rounded,
                                iconColor: Colors.white,
                                backgroundColor: Colors.transparent,
                                onPressed: () => _pickAndAddImage(ImageSource.camera),
                              ),
                            ],
                          ),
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
