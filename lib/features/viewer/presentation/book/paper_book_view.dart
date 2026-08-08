import 'dart:math';
import 'package:flutter/material.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';
import 'controller/page_turn_controller.dart';
import 'mesh/page_mesh.dart';
import 'mesh/page_mesh_builder.dart';
import 'mesh/page_vertex.dart';
import 'mesh/perspective_projector.dart';
import 'physics/page_turn_physics.dart';
import 'rendering/page_mesh_painter.dart';
import 'rendering/page_shadow_painter.dart';
import 'rendering/page_stack_painter.dart';
import 'rendering/spine_painter.dart';

/// Interactive Paper-style Book Viewer using a 3D deformable textured mesh.
class PaperBookView extends StatefulWidget {
  const PaperBookView({
    super.key,
    required this.sketches,
    required this.onPageChanged,
    this.initialSpread = 0,
    this.meshColumns = 32,
    this.meshRows = 6,
  });

  final List<SketchEntity> sketches;
  final ValueChanged<int> onPageChanged;
  final int initialSpread;
  final int meshColumns;
  final int meshRows;

  @override
  State<PaperBookView> createState() => _PaperBookViewState();
}

class _PaperBookViewState extends State<PaperBookView>
    with SingleTickerProviderStateMixin {
  late final PageTurnController _controller;
  final PerspectiveProjector _projector = const PerspectiveProjector();
  final PageTurnPhysics _physics = const PageTurnPhysics();

  PageMesh? _cachedMesh;
  Size _lastPageSize = Size.zero;

  int get _spreadCount => max(1, (widget.sketches.length + 1) ~/ 2);

  @override
  void initState() {
    super.initState();
    _controller = PageTurnController(vsync: this);
    _controller.updateSpreadCount(_spreadCount);
    _controller.setSpreadIndex(widget.initialSpread);
    _controller.addListener(_onControllerTick);
  }

  @override
  void didUpdateWidget(covariant PaperBookView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateSpreadCount(_spreadCount);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerTick);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerTick() {
    setState(() {});
  }

  PageMesh _getOrBuildMesh(Size pageSize) {
    if (_cachedMesh == null || _lastPageSize != pageSize) {
      _lastPageSize = pageSize;
      _cachedMesh = PageMeshBuilder.buildGrid(
        pageWidth: pageSize.width,
        pageHeight: pageSize.height,
        columns: widget.meshColumns,
        rows: widget.meshRows,
      );
    }
    return _cachedMesh!;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sketches.isEmpty) {
      return const Center(
        child: Text(
          'No pages yet. Tap + to add some!',
          style: TextStyle(color: Color(0xFF7D8F7B), fontSize: 16),
        ),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final pw = constraints.maxWidth * 0.46;
      final ph = min(pw * 1.35, constraints.maxHeight * 0.52);
      final pageSize = Size(pw, ph);
      final cx = constraints.maxWidth / 2;
      final ty = (constraints.maxHeight - ph) / 2;

      final mesh = _getOrBuildMesh(pageSize);
      final state = _controller.state;

      // Deform 3D vertices using fold physics
      final List<PageVertex> deformedVertices = state.isResting
          ? mesh.vertices
          : _physics.deformMesh(
              mesh: mesh,
              state: state,
              pageSize: pageSize,
            );

      final castShadowGeo = _physics.computeCastShadow(
        state: state,
        pageSize: pageSize,
      );

      final leftIdx = _controller.spreadIndex * 2;
      final rightIdx = _controller.spreadIndex * 2 + 1;

      return Container(
        color: Colors.transparent,
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1 ─ Left Stack depth
            Positioned(
              left: cx - pw,
              top: ty,
              child: CustomPaint(
                size: pageSize,
                painter: PageStackPainter(
                  isRight: false,
                  spreadCount: _spreadCount,
                  currentIndex: _controller.spreadIndex,
                ),
              ),
            ),

            // 2 ─ Right Stack depth
            Positioned(
              left: cx,
              top: ty,
              child: CustomPaint(
                size: pageSize,
                painter: PageStackPainter(
                  isRight: true,
                  spreadCount: _spreadCount,
                  currentIndex: _controller.spreadIndex,
                ),
              ),
            ),

            // 3 ─ Base Pages underneath
            Positioned(
              left: cx - pw,
              top: ty,
              child: SizedBox(
                width: pw,
                height: ph,
                child: _card(state.isForward ? leftIdx : leftIdx - 2),
              ),
            ),
            Positioned(
              left: cx,
              top: ty,
              child: SizedBox(
                width: pw,
                height: ph,
                child: _card(state.isForward ? rightIdx + 2 : rightIdx),
              ),
            ),

            // 4 ─ Cast Shadow on revealed page
            if (!state.isResting)
              Positioned(
                left: state.isForward ? cx : cx - pw,
                top: ty,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: pageSize,
                    painter: PageShadowPainter(
                      geometry: castShadowGeo,
                      isForward: state.isForward,
                      pageHeight: ph,
                    ),
                  ),
                ),
              ),

            // 5 ─ Turning Mesh Leaf (Hardware drawVertices)
            if (!state.isResting)
              Positioned(
                left: state.isForward ? cx : cx - pw,
                top: ty,
                child: CustomPaint(
                  size: pageSize,
                  painter: PageMeshPainter(
                    mesh: mesh,
                    deformedVertices: deformedVertices,
                    frontImage: null, // Texture hooks
                    backImage: null,
                    state: state,
                    projector: _projector,
                    pageSize: pageSize,
                  ),
                ),
              ),

            // 6 ─ Center Spine Crease
            Positioned(
              left: cx - 8,
              top: ty,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size(16, ph),
                  painter: const SpinePainter(),
                ),
              ),
            ),

            // 7 ─ Left/Right Interactive Gesture Detectors
            Positioned(
              left: cx - pw,
              top: ty,
              width: pw,
              height: ph,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _controller.handlePanStart,
                onHorizontalDragUpdate: (d) => _controller.handlePanUpdate(
                  d,
                  pageSize: pageSize,
                  isForward: false,
                ),
                onHorizontalDragEnd: (d) => _controller.handlePanEnd(
                  d,
                  pageSize: pageSize,
                  onSpreadChanged: widget.onPageChanged,
                ),
              ),
            ),
            Positioned(
              left: cx,
              top: ty,
              width: pw,
              height: ph,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _controller.handlePanStart,
                onHorizontalDragUpdate: (d) => _controller.handlePanUpdate(
                  d,
                  pageSize: pageSize,
                  isForward: true,
                ),
                onHorizontalDragEnd: (d) => _controller.handlePanEnd(
                  d,
                  pageSize: pageSize,
                  onSpreadChanged: widget.onPageChanged,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _card(int idx) {
    if (idx < 0 || idx >= widget.sketches.length) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFDFBF7),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: const Center(
          child: Icon(Icons.add_photo_alternate_outlined,
              color: Colors.black12, size: 28),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF7),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: const Center(
        child: Icon(Icons.image_outlined, color: Colors.black26, size: 32),
      ),
    );
  }
}
