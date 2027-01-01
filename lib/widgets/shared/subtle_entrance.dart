import 'package:flutter/material.dart';

/// Animação leve de entrada (SH4).
/// Quando "reduzir animações" está ligado (`MediaQuery.disableAnimations`),
/// renderiza o filho imediatamente sem animação.
class SubtleEntrance extends StatefulWidget {
  const SubtleEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    this.offsetY = 10,
  });

  final Widget child;
  final Duration duration;
  final double offsetY;

  @override
  State<SubtleEntrance> createState() => _SubtleEntranceState();
}

class _SubtleEntranceState extends State<SubtleEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
