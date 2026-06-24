import 'dart:io';
import 'package:flutter/material.dart';
import '../../../notebooks/domain/entities/notebook_entity.dart';

class NotebookCarousel extends StatefulWidget {
  const NotebookCarousel({
    super.key,
    required this.notebooks,
    required this.onNotebookTap,
    required this.onPageChanged,
  });

  final List<NotebookEntity> notebooks;
  final ValueChanged<NotebookEntity> onNotebookTap;
  final ValueChanged<int> onPageChanged;

  @override
  State<NotebookCarousel> createState() => _NotebookCarouselState();
}

class _NotebookCarouselState extends State<NotebookCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // viewportFraction controla qué tanto se asoman las tarjetas de los costados
    _pageController = PageController(viewportFraction: 0.7);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.notebooks.isEmpty) {
      return const Center(
        child: Text('No notebooks yet. Tap + to create one.'),
      );
    }

    return Column(
      children: [
        // Título del cuaderno actual
        Text(
          widget.notebooks[_currentIndex].title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        // Subtítulo con ícono
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.pages_outlined, size: 16, color: Colors.black54),
            const SizedBox(width: 8),
            Text(
              '0 Pages', // En el futuro contaremos las páginas
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: 32),
        
        // Carrusel
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.notebooks.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
              widget.onPageChanged(index);
            },
            itemBuilder: (context, index) {
              final notebook = widget.notebooks[index];
              return AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  double value = 1.0;
                  if (_pageController.position.haveDimensions) {
                    value = _pageController.page! - index;
                    // Escalar la tarjeta según qué tan lejos esté del centro
                    value = (1 - (value.abs() * 0.2)).clamp(0.8, 1.0);
                  }
                  
                  return Center(
                    child: Transform.scale(
                      scale: value,
                      child: child,
                    ),
                  );
                },
                child: GestureDetector(
                  onTap: () => widget.onNotebookTap(notebook),
                  child: Hero(
                    tag: 'notebook_cover_${notebook.id}',
                    child: _NotebookCoverCard(notebook: notebook),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NotebookCoverCard extends StatelessWidget {
  const _NotebookCoverCard({required this.notebook});

  final NotebookEntity notebook;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: notebook.coverImagePath != null
          ? Image.file(
              File(notebook.coverImagePath!),
              fit: BoxFit.cover,
            )
          : Container(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
              child: const Center(
                child: Icon(Icons.menu_book_rounded, size: 64, color: Colors.black26),
              ),
            ),
    );
  }
}
