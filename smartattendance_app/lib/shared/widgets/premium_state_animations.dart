// ============================================================================
// ARCHIVO: premium_state_animations.dart
// QUÉ HACE: Widgets de animación orientados a estado y listas: `PulseAlert`,
//           `CountAnimation` y `StaggeredListView`.
// PARA QUÉ SIRVE: Provee feedback numérico, alertas pulsantes y cascadas
//                 escalonadas respetando `dispose()` determinista.
// CÓMO FUNCIONA: Controladores `SingleTickerProviderStateMixin` liberados al
//                desmontar y respeto a preferencias de movimiento reducido.
// POR QUÉ: Divide `premium_animations.dart` por SRP (< 199 líneas físicas).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'premium_animations.dart';

/// Pulso sutil (1.0 <-> 1.05) para alertas activas con limpieza determinista.
class PulseAlert extends StatefulWidget {
  final Widget child;
  final bool isActive;

  const PulseAlert({super.key, required this.child, this.isActive = true});

  @override
  State<PulseAlert> createState() => _PulseAlertState();
}

class _PulseAlertState extends State<PulseAlert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.isActive) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PulseAlert oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      widget.isActive
          ? _controller.repeat(reverse: true)
          : (_controller..stop()).reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return ScaleTransition(scale: _animation, child: widget.child);
  }
}

/// Animación de contador numérico de 0 hasta `target` para métricas KPI.
class CountAnimation extends StatefulWidget {
  final int target;
  final Duration duration;
  final TextStyle? style;

  const CountAnimation({
    super.key,
    required this.target,
    this.duration = const Duration(milliseconds: 1000),
    this.style,
  });

  @override
  State<CountAnimation> createState() => _CountAnimationState();
}

class _CountAnimationState extends State<CountAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this);
    _animation = Tween<double>(
      begin: 0,
      end: widget.target.toDouble(),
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
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(widget.target.toString(), style: widget.style);
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) =>
          Text(_animation.value.round().toString(), style: widget.style),
    ).animate().fadeIn(duration: const Duration(milliseconds: 300));
  }
}

/// Aplica entrada escalonada (`FadeIn`) a una columna de widgets.
class StaggeredListView extends StatelessWidget {
  final List<Widget> children;
  final Duration staggerDelay;

  const StaggeredListView({
    super.key,
    required this.children,
    this.staggerDelay = const Duration(milliseconds: 100),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children.asMap().entries.map((entry) {
        return FadeIn(
          delay: Duration(milliseconds: entry.key * staggerDelay.inMilliseconds),
          child: entry.value,
        );
      }).toList(),
    );
  }
}
