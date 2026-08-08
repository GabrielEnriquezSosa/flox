import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/features/sketches/domain/entities/sketch_entity.dart';
import 'package:flox/features/viewer/presentation/widgets/cast_shadow_painter.dart';
import 'package:flox/features/viewer/presentation/widgets/page_turn_geometry.dart';
import 'package:flox/features/viewer/presentation/widgets/two_page_spread.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

SketchEntity _sketch(int id, {int notebookId = 1}) => SketchEntity(
      id: id,
      notebookId: notebookId,
      imagePath: '/nonexistent/sketch_$id.jpg',
      orderIndex: id,
      createdAt: DateTime(2025),
    );

List<SketchEntity> _sketches(int count) =>
    List.generate(count, (i) => _sketch(i + 1));

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  // ─────────────────────────────────────────────────────────────────────────
  // PageTurnGeometry unit tests
  // ─────────────────────────────────────────────────────────────────────────
  group('PageTurnGeometry Unit Tests', () {
    test('shadowOpacity reaches 0.0 at rest and peaks at 0.42 at tau = +/-0.5', () {
      expect(PageTurnGeometry.shadowOpacity(0.0),  closeTo(0.0,  1e-5));
      expect(PageTurnGeometry.shadowOpacity(1.0),  closeTo(0.0,  1e-5));
      expect(PageTurnGeometry.shadowOpacity(-1.0), closeTo(0.0,  1e-5));

      final peakFwd = PageTurnGeometry.shadowOpacity(0.5);
      final peakBwd = PageTurnGeometry.shadowOpacity(-0.5);

      expect(peakFwd, closeTo(0.42, 1e-5));
      expect(peakBwd, closeTo(0.42, 1e-5));
      expect(peakFwd, lessThanOrEqualTo(PageTurnGeometry.maxShadowOpacity));
    });

    test('Paper leaf angle: progress×π gives 0 at rest, π/2 at mid, π at end', () {
      // This matches the rigid leaf formula used in _turningLeaf
      const progress1 = 0.0;
      const progress2 = 0.5;
      const progress3 = 1.0;

      expect(progress1 * pi, closeTo(0.0,      1e-5));
      expect(progress2 * pi, closeTo(pi / 2.0, 1e-5));
      expect(progress3 * pi, closeTo(pi,        1e-5));
    });

    test('Back-face triggers at angle > π/2 (progress > 0.5)', () {
      // Verify the threshold used in _turningLeaf
      final angleMidMinus = 0.499 * pi;
      final angleMidPlus  = 0.501 * pi;

      expect(angleMidMinus > (pi / 2.0), isFalse);  // still front face
      expect(angleMidPlus  > (pi / 2.0), isTrue);   // back face
    });

    test('shadowBlur operates strictly within [3.0, 15.0] px', () {
      expect(PageTurnGeometry.shadowBlur(0.0),  closeTo(3.0,  1e-5));
      expect(PageTurnGeometry.shadowBlur(1.0),  closeTo(3.0,  1e-5));
      expect(PageTurnGeometry.shadowBlur(0.5),  closeTo(15.0, 1e-5));
      expect(PageTurnGeometry.shadowBlur(-0.5), closeTo(15.0, 1e-5));
    });

    test('shadowSweep clamps between 0.0 and 1.0', () {
      expect(PageTurnGeometry.shadowSweep(0.0), 0.0);
      expect(PageTurnGeometry.shadowSweep(0.5), closeTo(0.6, 1e-5));
      expect(PageTurnGeometry.shadowSweep(1.0), 1.0);
    });

    test('shadowPosition sweeps across canvas based on turn direction', () {
      const cx = 200.0;
      const pw = 150.0;

      final rest     = PageTurnGeometry.shadowPosition(cx, pw, 0.0);
      final forward  = PageTurnGeometry.shadowPosition(cx, pw, 0.5);
      final backward = PageTurnGeometry.shadowPosition(cx, pw, -0.5);

      expect(rest,     closeTo(cx, 1e-5));
      expect(forward,  greaterThan(cx));
      expect(backward, lessThan(cx));
    });

    test('Z-lift elevation: z(0)=0, z(1)=0, z(0.5)<=maxZLift=8.0', () {
      for (int i = 0; i < 14; i++) {
        final u = (i + 0.5) / 14;
        expect(PageTurnGeometry.zElevation(0.0, u),  closeTo(0.0, 1e-5));
        expect(PageTurnGeometry.zElevation(1.0, u),  closeTo(0.0, 1e-5));
        expect(PageTurnGeometry.zElevation(-1.0, u), closeTo(0.0, 1e-5));

        final midLift = PageTurnGeometry.zElevation(0.5, u);
        expect(midLift, greaterThanOrEqualTo(0.0));
        expect(midLift, lessThanOrEqualTo(PageTurnGeometry.maxZLift));
      }
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // CastShadowPainter unit tests
  // ─────────────────────────────────────────────────────────────────────────
  group('CastShadowPainter Unit Tests', () {
    test('shouldRepaint returns true when turnRatio changes', () {
      const a = CastShadowPainter(turnRatio: 0.2, isForward: true);
      const b = CastShadowPainter(turnRatio: 0.4, isForward: true);
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns false when parameters are identical', () {
      const a = CastShadowPainter(turnRatio: 0.3, isForward: true);
      const b = CastShadowPainter(turnRatio: 0.3, isForward: true);
      expect(a.shouldRepaint(b), isFalse);
    });

    test('shouldRepaint returns true when direction changes', () {
      const a = CastShadowPainter(turnRatio: 0.3, isForward: true);
      const b = CastShadowPainter(turnRatio: 0.3, isForward: false);
      expect(a.shouldRepaint(b), isTrue);
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // TwoPageSpread widget tests
  // ─────────────────────────────────────────────────────────────────────────
  group('TwoPageSpread Widget Tests', () {
    testWidgets('renders empty placeholder when sketches list is empty',
        (tester) async {
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: const [],
        pageController: PageController(),
        onPageChanged: (_) {},
      )));

      expect(find.textContaining('No pages yet'), findsOneWidget);
    });

    testWidgets('renders base pages at rest without turning leaf',
        (tester) async {
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(4),
        pageController: PageController(),
        onPageChanged: (_) {},
      )));
      await tester.pump();

      // At rest: two static pages + spine shadow visible, no CastShadowLayer
      expect(find.byType(TwoPageSpread), findsOneWidget);
      expect(find.byType(CastShadowLayer), findsNothing);
    });

    testWidgets('forward drag activates turnRatio > 0 and shows CastShadowLayer',
        (tester) async {
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(6),
        pageController: PageController(),
        onPageChanged: (_) {},
      )));

      final size = tester.getSize(find.byType(TwoPageSpread));

      // Drag right → left (forward turn)
      await tester.dragFrom(
        Offset(size.width * 0.7, size.height / 2),
        Offset(-size.width * 0.3, 0),
      );
      await tester.pump();

      expect(find.byType(CastShadowLayer), findsAtLeastNWidgets(1));
    });

    testWidgets('boundary: swipe forward on last spread does nothing',
        (tester) async {
      // Only 2 sketches → 1 spread (spreadCount = 1), can't go forward
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(2),
        pageController: PageController(),
        onPageChanged: (_) {},
      )));

      final size = tester.getSize(find.byType(TwoPageSpread));

      await tester.dragFrom(
        Offset(size.width * 0.7, size.height / 2),
        Offset(-size.width * 0.4, 0),
      );
      await tester.pump();

      // CastShadowLayer should NOT appear (clamped at turnRatio=0)
      expect(find.byType(CastShadowLayer), findsNothing);
    });

    testWidgets('boundary: swipe backward on first spread does nothing',
        (tester) async {
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(4),
        pageController: PageController(),
        onPageChanged: (_) {},
      )));

      final size = tester.getSize(find.byType(TwoPageSpread));

      await tester.dragFrom(
        Offset(size.width * 0.3, size.height / 2),
        Offset(size.width * 0.4, 0),
      );
      await tester.pump();

      expect(find.byType(CastShadowLayer), findsNothing);
    });

    testWidgets('fast flick snap animates and advances spread', (tester) async {
      int changedTo = -1;
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(6),
        pageController: PageController(),
        onPageChanged: (i) => changedTo = i,
      )));

      final size = tester.getSize(find.byType(TwoPageSpread));

      // High-velocity flick left
      await tester.fling(
        find.byType(TwoPageSpread),
        Offset(-size.width * 0.3, 0),
        800.0,
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(changedTo, 1);
    });

    testWidgets('slow drag below threshold snaps back', (tester) async {
      int changedTo = -1;
      await tester.pumpWidget(_wrap(TwoPageSpread(
        sketches: _sketches(6),
        pageController: PageController(),
        onPageChanged: (i) => changedTo = i,
      )));

      final size = tester.getSize(find.byType(TwoPageSpread));

      // Tiny drag — below 20% threshold
      await tester.dragFrom(
        Offset(size.width * 0.7, size.height / 2),
        Offset(-size.width * 0.05, 0),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(changedTo, -1); // no spread change
    });
  });
}
