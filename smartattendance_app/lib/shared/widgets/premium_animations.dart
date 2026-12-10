// ============================================================================
// ARCHIVO: premium_animations.dart
// QUÉ HACE: Colección de microinteracciones y transiciones de entrada:
//           `FadeIn`, `ScaleIn`, `SlideIn`, `HoverElevation` y `RippleButton`.
// PARA QUÉ SIRVE: Centraliza los tokens de movimiento expresivo Material 3
//                 y re-exporta skeletons y animaciones de estado.
// CÓMO FUNCIONA: Envuelve widgets con `flutter_animate` y `AnimatedContainer`
//                respetando `MediaQuery.disableAnimationsOf(context)`.
// POR QUÉ: Mantiene el archivo < 199 líneas físicas aplicando SRP.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';

export 'premium_skeletons.dart';
export 'premium_state_animations.dart';

/// Aparición suave con opacidad de 0 a 1.
class FadeIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  const FadeIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.delay = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child.animate().fadeIn(
          duration: duration,
          delay: delay,
          curve: Curves.easeOut,
        );
  }
}

/// Entrada con escala de 0.9 a 1.0 y desaceleración suave.
class ScaleIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  const ScaleIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.delay = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child.animate().scale(
          duration: duration,
          delay: delay,
          curve: Curves.easeOutBack,
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
        );
  }
}

/// Entrada deslizante direccional combinada con opacidad progresiva.
class SlideIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final Offset beginOffset;

  const SlideIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.delay = Duration.zero,
    this.beginOffset = const Offset(0, 0.3),
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child
        .animate()
        .slide(
          duration: duration,
          delay: delay,
          curve: Curves.easeOut,
          begin: beginOffset,
          end: Offset.zero,
        )
        .fadeIn();
  }
}

/// Eleva la sombra del hijo cuando el cursor pasa por encima en escritorio.
class HoverElevation extends StatefulWidget {
  final Widget child;
  final double elevation;
  final Duration duration;

  const HoverElevation({
    super.key,
    required this.child,
    this.elevation = 8.0,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  State<HoverElevation> createState() => _HoverElevationState();
}

class _HoverElevationState extends State<HoverElevation> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: widget.duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 24,
                    offset: Offset(0, widget.elevation),
                  ),
                ]
              : [],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Botón con efecto ripple Material 3 personalizable.
class RippleButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? rippleColor;

  const RippleButton({
    super.key,
    required this.child,
    this.onTap,
    this.rippleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: rippleColor ?? AppColors.primary.withValues(alpha: 0.2),
        highlightColor: rippleColor ?? AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: child,
      ),
    );
  }
}
