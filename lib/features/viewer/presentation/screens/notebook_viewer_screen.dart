import 'package:flutter/foundation.dart';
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
    try {
      if (defaultTargetPlatform == TargetPlatform.macOS && source == ImageSource.camera) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La cámara no está disponible en macOS. Usa la Galería.'),
            ),
          );
        }
        return;
      }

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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al seleccionar imagen: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sketchesAsync = ref.watch(sketchesProvider(widget.notebookId));
    final pagesCount = sketchesAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF3EFE9), 
      body: GestureDetector(
        onTap: _toggleMenus,
        onScaleUpdate: (details) {
          if (details.scale < 0.8) {
            Navigator.of(context).pop();
          }
        },
        child: Stack(
          children: [
            // Contenido Principal: El visor de hojas 3D CoverFlow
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
                      // Top Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircularActionButton(
                                  icon: Icons.arrow_back_rounded,
                                  iconColor: Colors.white,
                                  backgroundColor: const Color(0xFF7D8F7B),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 12),
                                CircularActionButton(
                                  icon: Icons.grid_view_rounded,
                                  iconColor: Colors.white,
                                  backgroundColor: const Color(0xFF7D8F7B),
                                  onPressed: _openEditModal,
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                CircularActionButton(
                                  icon: Icons.search_rounded,
                                  iconColor: Colors.white,
                                  backgroundColor: const Color(0xFF7D8F7B),
                                  onPressed: () {},
                                ),
                                const SizedBox(width: 12),
                                CircularActionButton(
                                  icon: Icons.menu_rounded,
                                  iconColor: Colors.white,
                                  backgroundColor: const Color(0xFF7D8F7B),
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 12),
                      // Center Title & Subtitle
                      Text(
                        widget.notebookTitle,
                        style: const TextStyle(
                          color: Color(0xFF7D8F7B),
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.edit_off_outlined, size: 16, color: Color(0xFF7D8F7B)),
                          const SizedBox(width: 6),
                          Text(
                            '$pagesCount Pages',
                            style: const TextStyle(
                              color: Color(0xFF7D8F7B),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      
                      const Spacer(),
                      
                      // Bottom Action Buttons (4 botones redondos separados como en el video)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 32.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularActionButton(
                              icon: Icons.more_horiz_rounded,
                              iconColor: const Color(0xFF7D8F7B),
                              backgroundColor: Colors.white,
                              onPressed: () {},
                            ),
                            const SizedBox(width: 16),
                            CircularActionButton(
                              icon: Icons.ios_share_rounded,
                              iconColor: const Color(0xFF7D8F7B),
                              backgroundColor: Colors.white,
                              onPressed: () {},
                            ),
                            const SizedBox(width: 16),
                            CircularActionButton(
                              icon: Icons.delete_outline_rounded,
                              iconColor: const Color(0xFF7D8F7B),
                              backgroundColor: Colors.white,
                              onPressed: () {},
                            ),
                            const SizedBox(width: 16),
                            CircularActionButton(
                              icon: Icons.add_rounded,
                              iconColor: const Color(0xFF7D8F7B),
                              backgroundColor: Colors.white,
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  builder: (_) => SafeArea(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ListTile(
                                          leading: const Icon(Icons.photo_library),
                                          title: const Text('Galería'),
                                          onTap: () {
                                            Navigator.pop(context);
                                            _pickAndAddImage(ImageSource.gallery);
                                          },
                                        ),
                                        ListTile(
                                          leading: const Icon(Icons.camera_alt),
                                          title: const Text('Cámara'),
                                          onTap: () {
                                            Navigator.pop(context);
                                            _pickAndAddImage(ImageSource.camera);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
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
