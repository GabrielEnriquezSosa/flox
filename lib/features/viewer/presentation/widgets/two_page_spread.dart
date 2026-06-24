import 'dart:io';
import 'package:flutter/material.dart';
import 'package:page_curl_effect/page_curl_effect.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';

class TwoPageSpread extends StatefulWidget {
  const TwoPageSpread({
    super.key,
    required this.sketches,
    required this.pageController,
    required this.onPageChanged,
  });

  final List<SketchEntity> sketches;
  final PageController pageController; 
  final ValueChanged<int> onPageChanged;

  @override
  State<TwoPageSpread> createState() => _TwoPageSpreadState();
}

class _TwoPageSpreadState extends State<TwoPageSpread> {
  PageCurlController? _pageCurlController;
  int _currentIndex = 0;

  @override
  void didUpdateWidget(TwoPageSpread oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sketches.length != widget.sketches.length) {
      _pageCurlController = null; // Fuerza a recrearlo en el build
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sketches.isEmpty) {
      return const Center(child: Text('No pages yet. Tap + to add some!'));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 32.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _pageCurlController ??= PageCurlController(
            Size(constraints.maxWidth, constraints.maxHeight),
            pageCurlIndex: _currentIndex,
            numberOfPage: widget.sketches.isEmpty ? 1 : widget.sketches.length,
          );
          
          return Stack(
            children: [
              // Efecto visual de cuaderno base
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF2EDDF),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
              ),
              
              // Lomo de libro centrado visual
              Center(
                child: Container(
                  width: 10,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                ),
              ),

              // Animación de Curl Effect
              PageCurlEffect(
                pageCurlController: _pageCurlController!,
                pageBuilder: (context, index) {
                  final sketch = widget.sketches[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDFBF7), // Color de la hoja base
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.file(
                      File(sketch.imagePath),
                      fit: BoxFit.contain,
                    ),
                  );
                },
                onForwardComplete: () {
                  setState(() {
                    _currentIndex = _pageCurlController!.pageCurlIndex;
                  });
                  widget.onPageChanged(_currentIndex);
                },
                onBackwardComplete: () {
                  setState(() {
                    _currentIndex = _pageCurlController!.pageCurlIndex;
                  });
                  widget.onPageChanged(_currentIndex);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
