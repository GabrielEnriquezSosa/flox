import 'dart:io';
import 'package:flutter/material.dart';
import 'package:page_flip_builder/page_flip_builder.dart';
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
  int _currentSpreadIndex = 0;
  GlobalKey<PageFlipBuilderState> _flipKey = GlobalKey();
  
  bool _isAnimating = false;
  bool _isTurningBackward = false;

  int get _maxSpreadIndex {
    if (widget.sketches.isEmpty) return 0;
    return (widget.sketches.length - 1) ~/ 2;
  }

  void _turnPage(bool backward) {
    if (_isAnimating) return;
    
    if (backward && _currentSpreadIndex > 0) {
      setState(() {
        _isAnimating = true;
        _isTurningBackward = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _flipKey.currentState?.flip();
      });
    } else if (!backward && _currentSpreadIndex < _maxSpreadIndex) {
      setState(() {
        _isAnimating = true;
        _isTurningBackward = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _flipKey.currentState?.flip();
      });
    }
  }

  Widget _buildPage(int index, bool isRight) {
    if (index < 0 || index >= widget.sketches.length) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFDFBF7),
          borderRadius: isRight 
            ? const BorderRadius.horizontal(right: Radius.circular(16))
            : const BorderRadius.horizontal(left: Radius.circular(16)),
        ),
        child: const Center(child: Icon(Icons.add_photo_alternate_outlined, color: Colors.black12, size: 32)),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF7),
        borderRadius: isRight 
          ? const BorderRadius.horizontal(right: Radius.circular(16))
          : const BorderRadius.horizontal(left: Radius.circular(16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.file(File(widget.sketches[index].imagePath), fit: BoxFit.cover),
    );
  }

  Widget _buildTransparentHalf() {
    return const SizedBox.expand(); // Mitad invisible para no tapar la hoja estática
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sketches.isEmpty) {
      return const Center(child: Text('No pages yet. Tap + to add some!'));
    }

    int currLeft = _currentSpreadIndex * 2;
    int currRight = _currentSpreadIndex * 2 + 1;
    int nextLeft = (_currentSpreadIndex + 1) * 2;
    int nextRight = (_currentSpreadIndex + 1) * 2 + 1;
    int prevLeft = (_currentSpreadIndex - 1) * 2;
    int prevRight = (_currentSpreadIndex - 1) * 2 + 1;

    // ── CAPA BASE (Lo que se ve fijo o se revela debajo) ──
    Widget baseLeft = _buildPage(currLeft, false);
    Widget baseRight = _buildPage(currRight, true);

    if (_isAnimating) {
      if (!_isTurningBackward) {
        baseRight = _buildPage(nextRight, true); // Ya revela la página siguiente a la derecha
      } else {
        baseLeft = _buildPage(prevLeft, false); // Ya revela la página anterior a la izquierda
      }
    }

    // ── CAPA VOLADORA FRENTE (La hoja que se despega) ──
    Widget topFrontLeft = _buildTransparentHalf();
    Widget topFrontRight = _buildTransparentHalf();
    
    if (_isAnimating) {
      if (!_isTurningBackward) {
        topFrontRight = _buildPage(currRight, true); // La hoja derecha vuela hacia la izq
      } else {
        topFrontLeft = _buildPage(currLeft, false); // La hoja izquierda vuela hacia la der
      }
    }

    // ── CAPA VOLADORA DORSO (Lo que cae al otro lado) ──
    Widget topBackLeft = _buildTransparentHalf();
    Widget topBackRight = _buildTransparentHalf();

    if (_isAnimating) {
      if (!_isTurningBackward) {
        topBackLeft = _buildPage(nextLeft, false); // Aterriza en la izquierda con la foto correcta
      } else {
        topBackRight = _buildPage(prevRight, true); // Aterriza en la derecha con la foto correcta
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const double notebookAspectRatio = 1.45;
          double width = constraints.maxWidth;
          double height = width / notebookAspectRatio;

          if (height > constraints.maxHeight) {
            height = constraints.maxHeight;
            width = height * notebookAspectRatio;
          }

          return Center(
            child: SizedBox(
              width: width,
              height: height,
              child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0.0;
                  if (velocity < -300) {
                    _turnPage(false); // Swipe Izquierda (Adelante)
                  } else if (velocity > 300) {
                    _turnPage(true); // Swipe Derecha (Atrás)
                  }
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // ── GROSOR DEL LIBRO LIMPIO (Sin desorden) ─────────────
                    Transform.translate(offset: const Offset(-6, 3), child: Container(decoration: BoxDecoration(color: const Color(0xFFDDD8CE), borderRadius: BorderRadius.circular(16)))),
                    Transform.translate(offset: const Offset(-3, 1), child: Container(decoration: BoxDecoration(color: const Color(0xFFE8E3D9), borderRadius: BorderRadius.circular(16)))),
                    Transform.translate(offset: const Offset(6, 3), child: Container(decoration: BoxDecoration(color: const Color(0xFFDDD8CE), borderRadius: BorderRadius.circular(16)))),
                    Transform.translate(offset: const Offset(3, 1), child: Container(decoration: BoxDecoration(color: const Color(0xFFE8E3D9), borderRadius: BorderRadius.circular(16)))),

                    // ── RENDER BASE ────────────────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 15, spreadRadius: 1, offset: const Offset(0, 8))],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: baseLeft),
                          Expanded(child: baseRight),
                        ],
                      ),
                    ),

                    // ── ANIMACIÓN PAGE FLIP BUILDER ────────────────────────
                    PageFlipBuilder(
                      key: _flipKey,
                      interactiveFlipEnabled: false,
                      nonInteractiveAnimationDuration: const Duration(milliseconds: 600),
                      frontBuilder: (context) => Row(
                        children: [
                          Expanded(child: topFrontLeft),
                          Expanded(child: topFrontRight),
                        ],
                      ),
                      backBuilder: (context) => Row(
                        children: [
                          Expanded(child: topBackLeft),
                          Expanded(child: topBackRight),
                        ],
                      ),
                      onFlipComplete: (isFront) {
                        if (!isFront) {
                          setState(() {
                            if (_isTurningBackward) {
                              _currentSpreadIndex--;
                            } else {
                              _currentSpreadIndex++;
                            }
                            _isAnimating = false;
                            // Resetea el widget volador haciéndolo invisible de nuevo
                            _flipKey = GlobalKey(); 
                          });
                          widget.onPageChanged(_currentSpreadIndex * 2);
                        }
                      },
                    ),
                    
                    // ── SOMBRA FÍSICA DEL LOMO ─────────────────────────────
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 24,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.25),
                                Colors.black.withValues(alpha: 0.0),
                                Colors.black.withValues(alpha: 0.25),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
