import 'dart:io';
import 'package:flutter/material.dart';
import 'package:turn_page_transition/turn_page_transition.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';

class TwoPageSpread extends StatefulWidget {
  const TwoPageSpread({
    super.key,
    required this.sketches,
    required this.pageController,
    required this.onPageChanged,
  });

  final List<SketchEntity> sketches;
  final PageController pageController; // Ignorado por TurnPageView, pero lo dejamos por compatibilidad si se usaba arriba
  final ValueChanged<int> onPageChanged;

  @override
  State<TwoPageSpread> createState() => _TwoPageSpreadState();
}

class _TwoPageSpreadState extends State<TwoPageSpread> {
  final _turnController = TurnPageController();

  @override
  void dispose() {
    _turnController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sketches.isEmpty) {
      return const Center(child: Text('No pages yet. Tap + to add some!'));
    }

    final spreadCount = (widget.sketches.length / 2).ceil();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 32.0),
      child: TurnPageView.builder(
        controller: _turnController,
        itemCount: spreadCount == 0 ? 1 : spreadCount,
        useOnTap: false, // Desactivamos toque para avanzar por si interfiere con gestos
        onSwipe: (isForward) {
          widget.onPageChanged(_turnController.currentIndex);
        },
        overleafColorBuilder: (index) => const Color(0xFFEBE6D8),
        itemBuilder: (context, index) {
          final leftIndex = index * 2;
          final rightIndex = leftIndex + 1;

          final leftSketch = leftIndex < widget.sketches.length ? widget.sketches[leftIndex] : null;
          final rightSketch = rightIndex < widget.sketches.length ? widget.sketches[rightIndex] : null;

          return _BookSpread(
            leftSketch: leftSketch,
            rightSketch: rightSketch,
            isFirstSpread: index == 0,
            isLastSpread: index == spreadCount - 1,
          );
        },
      ),
    );
  }
}

class _BookSpread extends StatelessWidget {
  const _BookSpread({
    required this.leftSketch,
    required this.rightSketch,
    required this.isFirstSpread,
    required this.isLastSpread,
  });

  final SketchEntity? leftSketch;
  final SketchEntity? rightSketch;
  final bool isFirstSpread;
  final bool isLastSpread;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left Page
        Expanded(
          child: _StackedPage(
            isLeft: true,
            hasStack: !isFirstSpread,
            child: _buildPageContent(leftSketch),
          ),
        ),
        
        // Center Crease (Lomo)
        Container(
          width: 6,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.05),
                Colors.black.withValues(alpha: 0.0),
                Colors.black.withValues(alpha: 0.05),
                Colors.black.withValues(alpha: 0.15),
              ],
              stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
            ),
          ),
        ),

        // Right Page
        Expanded(
          child: _StackedPage(
            isLeft: false,
            hasStack: !isLastSpread,
            child: _buildPageContent(rightSketch),
          ),
        ),
      ],
    );
  }

  Widget _buildPageContent(SketchEntity? sketch) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFDFBF7),
      ),
      child: sketch != null
          ? Image.file(
              File(sketch.imagePath),
              fit: BoxFit.contain,
            )
          : null,
    );
  }
}

class _StackedPage extends StatelessWidget {
  const _StackedPage({
    required this.isLeft,
    required this.hasStack,
    required this.child,
  });

  final bool isLeft;
  final bool hasStack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final stackOffset = hasStack ? 6.0 : 0.0;
    
    final borderRadius = isLeft
        ? const BorderRadius.only(
            topLeft: Radius.circular(16),
            bottomLeft: Radius.circular(16),
          )
        : const BorderRadius.only(
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasStack) ...[
          Positioned(
            top: 8, bottom: 8,
            left: isLeft ? 0 : stackOffset * 2,
            right: isLeft ? stackOffset * 2 : 0,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEBE6D8),
                borderRadius: borderRadius,
                border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
              ),
            ),
          ),
          Positioned(
            top: 4, bottom: 4,
            left: isLeft ? stackOffset : stackOffset,
            right: isLeft ? stackOffset : stackOffset,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF2EDDF),
                borderRadius: borderRadius,
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
            ),
          ),
        ],
        Positioned(
          top: 0, bottom: 0,
          left: isLeft ? stackOffset * 2 : 0,
          right: isLeft ? 0 : stackOffset * 2,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFFDFBF7),
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: Offset(isLeft ? -2 : 2, 4),
                )
              ],
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
