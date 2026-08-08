import 'package:flutter/material.dart';
import '../physics/page_turn_physics.dart';
import 'page_turn_state.dart';

/// Controller managing drag kinematics, snap transitions, and page turn physics state.
class PageTurnController extends ChangeNotifier {
  PageTurnController({
    required TickerProvider vsync,
    this.physics = const PageTurnPhysics(),
    this.snapDuration = const Duration(milliseconds: 380),
  }) {
    _snapController = AnimationController(
      vsync: vsync,
      duration: snapDuration,
    )..addListener(_handleSnapTick);
  }

  final PageTurnPhysics physics;
  final Duration snapDuration;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  PageTurnState _state = PageTurnState.resting;
  PageTurnState get state => _state;

  int _spreadIndex = 0;
  int get spreadIndex => _spreadIndex;

  int _spreadCount = 1;
  int get spreadCount => _spreadCount;

  void updateSpreadCount(int count) {
    _spreadCount = count.clamp(1, 999999);
  }

  void setSpreadIndex(int index) {
    _spreadIndex = index.clamp(0, _spreadCount - 1);
    notifyListeners();
  }

  void handlePanStart(DragStartDetails details) {
    if (_snapController.isAnimating) {
      _snapController.stop();
    }
  }

  void handlePanUpdate(
    DragUpdateDetails details, {
    required Size pageSize,
    required bool isForward,
  }) {
    // Boundary guards
    if (isForward && _spreadIndex >= _spreadCount - 1) return;
    if (!isForward && _spreadIndex <= 0) return;

    _state = physics.computeState(
      pointer: details.localPosition,
      pageSize: pageSize,
      isForward: isForward,
    );
    notifyListeners();
  }

  void handlePanEnd(
    DragEndDetails details, {
    required Size pageSize,
    ValueChanged<int>? onSpreadChanged,
  }) {
    if (_state.isResting) return;

    final velocity = details.velocity.pixelsPerSecond.dx;
    final progress = _state.progress;
    final isForward = _state.isForward;

    final double target;
    if ((progress > 0.22 || (isForward && velocity < -350) || (!isForward && velocity > 350))) {
      target = 1.0;
    } else {
      target = 0.0;
    }

    _snapAnimation = Tween<double>(begin: progress, end: target).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );

    _snapController.forward(from: 0.0).then((_) {
      final oldIndex = _spreadIndex;
      if (target == 1.0) {
        if (isForward && _spreadIndex < _spreadCount - 1) {
          _spreadIndex++;
        } else if (!isForward && _spreadIndex > 0) {
          _spreadIndex--;
        }
      }
      _state = PageTurnState.resting.copyWith(isForward: isForward);
      notifyListeners();

      if (_spreadIndex != oldIndex && onSpreadChanged != null) {
        onSpreadChanged(_spreadIndex);
      }
    });
  }

  void _handleSnapTick() {
    if (_snapAnimation != null) {
      final currentProgress = _snapAnimation!.value;
      _state = _state.copyWith(progress: currentProgress);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }
}
