import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/tokens.dart';

bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Reveals its child with an entrance animation, then keeps a depth effect
/// computed directly from the scroll position on every frame.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal> with SingleTickerProviderStateMixin {
  static const _maxStagger = 8;
  late final Duration _delay = Motion.stagger * math.min(widget.index, _maxStagger);
  late final AnimationController _entrance =
      AnimationController(vsync: this, duration: Motion.reveal + _delay)..forward();
  late final Animation<double> _curve = CurvedAnimation(
    parent: _entrance,
    curve: Interval(_delay.inMilliseconds / (Motion.reveal + _delay).inMilliseconds, 1, curve: Motion.curve),
  );
  ScrollPosition? _position;
  double _scroll = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next == _position) return;
    _position?.removeListener(_measure);
    _position = next?..addListener(_measure);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    final box = context.findRenderObject() as RenderBox?;
    final viewport = _position?.context.notificationContext?.findRenderObject() as RenderBox?;
    if (box == null || viewport == null || !box.attached || !viewport.attached) return;
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    final height = viewport.size.height;
    final value = ((height - top) / (height * .22)).clamp(0.0, 1.0);
    if ((value - _scroll).abs() > .004) setState(() => _scroll = value);
  }

  @override
  void dispose() {
    _position?.removeListener(_measure);
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = math.min(_curve.value, _scroll);
        final transform = Matrix4.identity()
          ..setEntry(3, 2, .0012)
          ..translateByDouble(0.0, (1 - t) * 28, 0.0, 1.0)
          ..rotateX((1 - t) * .16);
        return Opacity(
          opacity: t,
          child: Transform(alignment: Alignment.topCenter, transform: transform, child: child),
        );
      },
    );
  }
}

/// Tactile press feedback for any tappable child (does not consume gestures).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});

  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? .965 : 1,
          duration: Motion.press,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Pointer-following 3D tilt with a soft lift, for cards on pointer devices.
class TiltCard extends StatefulWidget {
  const TiltCard({super.key, required this.child, this.maxTilt = .06});

  final Widget child;
  final double maxTilt;

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> {
  Offset _tilt = Offset.zero;
  bool _hover = false;

  void _track(PointerHoverEvent event, Size size) {
    if (size.isEmpty) return;
    final dx = (event.localPosition.dx / size.width - .5) * 2;
    final dy = (event.localPosition.dy / size.height - .5) * 2;
    setState(() => _tilt = Offset(dx, dy));
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return LayoutBuilder(
      builder: (context, constraints) => MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() {
          _hover = false;
          _tilt = Offset.zero;
        }),
        onHover: (event) => _track(event, constraints.biggest),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: _tilt),
          duration: Motion.hover,
          curve: Motion.curve,
          child: widget.child,
          builder: (context, value, child) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0011)
              ..translateByDouble(0.0, _hover ? -4.0 : 0.0, 0.0, 1.0)
              ..rotateX(-value.dy * widget.maxTilt)
              ..rotateY(value.dx * widget.maxTilt),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Fade-through page transition used when switching sections.
Widget pageTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(parent: animation, curve: Motion.curve);
  return FadeTransition(
    opacity: curved,
    child: ScaleTransition(
      scale: Tween(begin: .985, end: 1.0).animate(curved),
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .015), end: Offset.zero).animate(curved),
        child: child,
      ),
    ),
  );
}
