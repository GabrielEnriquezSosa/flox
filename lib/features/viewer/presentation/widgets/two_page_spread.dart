import 'dart:io';
import 'package:flutter/material.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';

class TwoPageSpread extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (sketches.isEmpty) {
      return const Center(child: Text('No pages yet. Add some sketches!'));
    }

    // Calculamos el número total de "pares" (spreads). 
    // Cada spread muestra la página izquierda (par) y derecha (impar).
    final spreadCount = (sketches.length / 2).ceil();

    return PageView.builder(
      controller: pageController,
      onPageChanged: onPageChanged,
      itemCount: spreadCount,
      itemBuilder: (context, index) {
        final leftIndex = index * 2;
        final rightIndex = leftIndex + 1;

        final leftSketch = leftIndex < sketches.length ? sketches[leftIndex] : null;
        final rightSketch = rightIndex < sketches.length ? sketches[rightIndex] : null;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Borde de páginas apiladas a la izquierda (solo si no es la primera página)
            if (index > 0) _buildStackedEdge(isLeft: true),
            
            // Página Izquierda
            Expanded(
              child: _buildPage(leftSketch, context, isLeft: true),
            ),
            
            // "Lomo" del libro (sombra en el medio)
            Container(
              width: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.1),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.1),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),

            // Página Derecha
            Expanded(
              child: _buildPage(rightSketch, context, isLeft: false),
            ),

            // Borde de páginas apiladas a la derecha (solo si no es la última página)
            if (index < spreadCount - 1) _buildStackedEdge(isLeft: false),
          ],
        );
      },
    );
  }

  Widget _buildPage(SketchEntity? sketch, BuildContext context, {required bool isLeft}) {
    if (sketch == null) {
      return Container(
        color: const Color(0xFFF0EAD6), // Color papel
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF0EAD6), // Color papel base
      ),
      child: Image.file(
        File(sketch.imagePath),
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildStackedEdge({required bool isLeft}) {
    // Simula el grosor de las hojas debajo
    return Container(
      width: 12,
      decoration: BoxDecoration(
        color: const Color(0xFFE8E2CE),
        border: Border(
          left: isLeft ? BorderSide(color: Colors.black.withValues(alpha: 0.1)) : BorderSide.none,
          right: !isLeft ? BorderSide(color: Colors.black.withValues(alpha: 0.1)) : BorderSide.none,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: Offset(isLeft ? 2 : -2, 0),
          )
        ]
      ),
    );
  }
}
